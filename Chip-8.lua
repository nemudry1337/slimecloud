-- @slimeos-icon-begin
-- ............
-- .##########.
-- .#........#.
-- .#.#.##.#.#.
-- .#..#..#..#.
-- .#.#.##.#.#.
-- .#........#.
-- .#.######.#.
-- .#........#.
-- .##########.
-- ..########..
-- ............
-- @slimeos-icon-end

-- CHIP-8 Emulator for SlimeOS & CC:Tweaked
local bitlib = bit32 or bit
if not bitlib then error("Bitwise library unavailable", 0) end

local args = { ... }

local function playTone()
  local pitch = 6
  local played = false
  if peripheral and peripheral.getNames then
    for _, name in ipairs(peripheral.getNames()) do
      local ok, ptype = pcall(peripheral.getType, name)
      if ok and ptype == "speaker" then
        local okP = pcall(peripheral.call, name, "playNote", "bit", 1.0, pitch)
        if not okP then pcall(peripheral.call, name, "playNote", "pling", 1.0, pitch) end
        played = true
      end
    end
  end
  if not played and commands then
    pcall(commands.execAsync, "/playsound note.bit @a ~ ~ ~")
  end
end

local function scanRoms()
  local list = {}
  local function walk(dir, depth)
    if depth > 2 or not fs.isDir(dir) then return end
    for _, item in ipairs(fs.list(dir)) do
      local p = fs.combine(dir, item)
      if fs.isDir(p) then
        if item ~= "rom" and item ~= ".slimeos" and item ~= "System Folder" then
          walk(p, depth + 1)
        end
      else
        local lo = item:lower()
        if lo:match("%.ch8$") or lo:match("%.c8$") or lo:match("%.rom$") then
          list[#list + 1] = { name = item, desc = "/" .. p, path = p }
        end
      end
    end
  end
  walk("", 0)
  return list
end

local FONT_SMALL = {
  0xF0, 0x90, 0x90, 0x90, 0xF0, 0x20, 0x60, 0x20, 0x20, 0x70,
  0xF0, 0x10, 0xF0, 0x80, 0xF0, 0xF0, 0x10, 0xF0, 0x10, 0xF0,
  0x90, 0x90, 0xF0, 0x10, 0x10, 0xF0, 0x80, 0xF0, 0x10, 0xF0,
  0xF0, 0x80, 0xF0, 0x90, 0xF0, 0xF0, 0x10, 0x20, 0x40, 0x40,
  0xF0, 0x90, 0xF0, 0x90, 0xF0, 0xF0, 0x90, 0xF0, 0x10, 0xF0,
  0xF0, 0x90, 0xF0, 0x90, 0x90, 0xE0, 0x90, 0xE0, 0x90, 0xE0,
  0xF0, 0x80, 0x80, 0x80, 0xF0, 0xE0, 0x90, 0x90, 0x90, 0xE0,
  0xF0, 0x80, 0xF0, 0x80, 0xF0, 0xF0, 0x80, 0xF0, 0x80, 0x80
}

-- особенности (quirks), true = как в классическом CHIP-8 на COSMAC VIP
local QUIRKS = {
  shiftVY = true, -- 8XY6/8XYE сдвигают VY и кладут результат в VX
  incI = true,    -- FX55/FX65 увеличивают I на X + 1
  dispWait = true, -- после DXYN ждать следующего кадра 60 Гц
  -- не из COSMAC VIP, а из интерпретатора для Amiga; нужно Spacefight 2091!
  addIFlag = true, -- FX1E: VF = 1, если I + VX > 0xFFF, иначе 0
}

local keyToChip8 = {}
local function bindKey(k, c8)
  if k then keyToChip8[k] = c8 end
end
-- Standard 4x4 CHIP-8 keypad:
-- 1 2 3 C   ->   1 2 3 4
-- 4 5 6 D   ->   Q W E R
-- 7 8 9 E   ->   A S D F
-- A 0 B F   ->   Z X C V
bindKey(keys.one, 0x1);   bindKey(keys.two, 0x2);   bindKey(keys.three, 0x3); bindKey(keys.four, 0xC)
bindKey(keys.q, 0x4);     bindKey(keys.w, 0x5);     bindKey(keys.e, 0x6);     bindKey(keys.r, 0xD)
bindKey(keys.a, 0x7);     bindKey(keys.s, 0x8);     bindKey(keys.d, 0x9);     bindKey(keys.f, 0xE)
bindKey(keys.z, 0xA);     bindKey(keys.x, 0x0);     bindKey(keys.c, 0xB);     bindKey(keys.v, 0xF)
local colorToHex = {}
for idx = 0, 15 do colorToHex[2 ^ idx] = string.format("%x", idx) end

-- цвета игры задаются точными RGB (в самом ROM палитры нет)
-- темы: { название, фон, пиксели }
local THEMES = {
  { "Classic", 0x000000, 0xFFFFFF },
  { "Green terminal", 0x001100, 0x33FF66 },
  { "Amber", 0x140A00, 0xFFB000 },
  { "Nokia", 0xC7F0D8, 0x43523D },
}
local themeIdx = 1

-- настройки на диске: в папке SlimeOS, а без неё в корне
local CFG_PATH = fs.isDir(".slimeos") and ".slimeos/chip8.cfg" or "chip8.cfg"
-- для каждой игры свои скорость и quirk-и с клавишами; addIFlag меняется в коде
local SAVED_QUIRKS = { "shiftVY", "incI", "dispWait" }
local DEFAULT_SPEED = 10
local DEFAULT_QUIRKS = {}
for _, key in ipairs(SAVED_QUIRKS) do DEFAULT_QUIRKS[key] = QUIRKS[key] end
local romSettings = {} -- путь к ROM -> настройки

local function loadConfig()
  if not fs.exists(CFG_PATH) or fs.isDir(CFG_PATH) then return end
  local f = fs.open(CFG_PATH, "r")
  if not f then return end
  local cfg = textutils.unserialize(f.readAll() or "")
  f.close()
  if type(cfg) ~= "table" then return end
  if THEMES[cfg.theme] then themeIdx = cfg.theme end
  if type(cfg.roms) == "table" then romSettings = cfg.roms end
end

local function saveConfig()
  local cfg = { theme = themeIdx, roms = romSettings }
  -- ошибка записи (диск полон или только для чтения) не должна ронять игру
  local ok, saved = pcall(function()
    local f = fs.open(CFG_PATH, "w")
    if not f then return false end
    f.write(textutils.serialize(cfg))
    f.close()
    return true
  end)
  return ok and saved
end

loadConfig()
-- эти 2 цвета интерфейс не использует, их и перекрашиваем под игру
local PAL = { colors.brown, colors.green }

local function put(x, y, text, fg, bg)
  term.setCursorPos(x, y)
  term.setTextColor(fg)
  term.setBackgroundColor(bg)
  term.write(text)
end

local function fillLine(y, bg)
  local w = term.getSize()
  put(1, y, string.rep(" ", w), bg, bg)
end

local function centerText(y, text, fg, bg)
  local w = term.getSize()
  text = text:sub(1, w)
  put(math.floor((w - #text) / 2) + 1, y, text, fg, bg)
end

local function drawHelp()
  local w, h = term.getSize()
  term.setBackgroundColor(colors.black)
  term.clear()
  fillLine(1, colors.blue)
  centerText(1, "How to play", colors.white, colors.blue)

  -- две клавиатуры рядом: ваша и игровая
  local mine = { "1234", "QWER", "ASDF", "ZXCV" }
  local game = { "123C", "456D", "789E", "A0BF" }
  local left = math.max(1, math.floor((w - 23) / 2) + 1)
  put(left, 3, "Your keys", colors.yellow, colors.black)
  put(left + 14, 3, "Game pad", colors.yellow, colors.black)
  for r = 1, 4 do
    for c = 1, 4 do
      local bg = (r + c) % 2 == 0 and colors.gray or colors.lightGray
      put(left + (c - 1) * 2, 3 + r, mine[r]:sub(c, c) .. " ", colors.white, bg)
      put(left + 14 + (c - 1) * 2, 3 + r, game[r]:sub(c, c) .. " ", colors.white, bg)
    end
    put(left + 10, 3 + r, "\26", colors.gray, colors.black)
  end

  local rows = {
    { "P", "Pause" }, { "Enter", "Start over" }, { "Tab", "Game list" },
    { "[ ]", "Speed -/+" }, { "Bksp", "Quit" },
    { "F1", "Color theme" }, { "F2", "Shift quirk" }, { "F3", "Sharp/full" },
    { "F4", "Memory quirk" }, { "F5", "Display wait" },
  }
  -- две колонки; на узком экране (карманный компьютер) одна
  local cols = w >= 38 and 2 or 1
  local perCol = math.ceil(#rows / cols)
  local colW = math.min(25, math.floor(w / cols))
  local x0 = math.floor((w - colW * cols) / 2) + 1
  local y0 = math.max(8, math.min(9, h - perCol))
  for i, row in ipairs(rows) do
    local x = x0 + math.floor((i - 1) / perCol) * colW
    local y = y0 + (i - 1) % perCol
    if y < h then
      put(x, y, row[1], colors.lightBlue, colors.black)
      put(x + 6, y, row[2], colors.white, colors.black)
    end
  end
  fillLine(h, colors.gray)
  centerText(h, "Press any key to go back", colors.white, colors.gray)
end

local lastPicked = nil

local function pickRomUI(roms)
  local sel = 1
  for i, r in ipairs(roms) do
    if r.path == lastPicked then sel = i end
  end
  local top, listTop, maxShow = 1, 4, 1

  -- значок платформы по расширению файла
  local BADGES = {
    ch8 = { "CH8", colors.lime }, c8 = { "CH8", colors.lime },
        rom = { "ROM", colors.lightGray },
  }

  local function draw()
    local w, h = term.getSize()
    -- рисуем в скрытое окно и показываем целиком, чтобы не мерцало
    local t = window and window.create(term.current(), 1, 1, w, h, false) or term

    local function put(x, y, text, fg, bg)
      t.setCursorPos(x, y)
      t.setTextColor(fg)
      t.setBackgroundColor(bg)
      t.write(text)
    end
    local function bar(y, bg) put(1, y, string.rep(" ", w), bg, bg) end
    local function center(y, text, fg, bg)
      text = text:sub(1, w)
      put(math.floor((w - #text) / 2) + 1, y, text, fg, bg)
    end

    t.setBackgroundColor(colors.black)
    t.clear()

    -- шапка
    bar(1, colors.blue)
    center(1, "\4 CHIP-8 ARCADE \4", colors.white, colors.blue)
    bar(2, colors.gray)
    center(2, "Classic games",
      colors.lightGray, colors.gray)
    put(1, 3, string.rep("\131", w), colors.gray, colors.black)

    maxShow = math.max(1, h - 6)
    if sel < top then top = sel end
    if sel > top + maxShow - 1 then top = sel - maxShow + 1 end
    top = math.max(1, math.min(top, #roms - maxShow + 1))

    if #roms == 0 then
      local mid = math.floor(h / 2)
      center(mid - 1, "No games found", colors.yellow, colors.black)
      center(mid + 1, ".ch8  .c8  .rom", colors.lightGray, colors.black)
      center(mid + 2, "Put them in / or /Downloads", colors.gray, colors.black)
      bar(h, colors.gray)
      center(h, "Press any key to exit", colors.white, colors.gray)
    else
      -- список
      for r = 1, maxShow do
        local idx = top + r - 1
        local item = roms[idx]
        if item then
          local y = listTop + r - 1
          local on = idx == sel
          local bg = on and colors.lightBlue or colors.black
          local base, ext = item.name:match("^(.*)%.([^%.]+)$")
          local badge = BADGES[(ext or ""):lower()] or BADGES.rom
          local nameW = math.max(0, w - 10)
          local name = (base or item.name):sub(1, nameW)
          put(2, y, on and "\16" or " ", colors.black, bg)
          put(3, y, " " .. name .. string.rep(" ", nameW - #name) .. " ",
            on and colors.black or colors.white, bg)
          put(w - 5, y, " " .. badge[1], colors.black, badge[2])
          put(w - 1, y, " ", colors.black, badge[2])
        end
      end

      -- полоса прокрутки
      if #roms > maxShow then
        local size = math.max(1, math.floor(maxShow * maxShow / #roms))
        local pos = math.floor((top - 1) / (#roms - maxShow) * (maxShow - size) + 0.5)
        for r = 0, maxShow - 1 do
          local thumb = r >= pos and r < pos + size
          put(w, listTop + r, " ", colors.white, thumb and colors.lightGray or colors.gray)
        end
      end

      -- путь и счётчик
      local count = sel .. "/" .. #roms
      local path = roms[sel].desc
      local room = math.max(1, w - #count - 4)
      if #path > room then path = ".." .. path:sub(-math.max(1, room - 2)) end
      put(2, h - 1, path, colors.lightGray, colors.black)
      put(w - #count, h - 1, count, colors.yellow, colors.black)

      bar(h, colors.gray)
      center(h, w >= 40 and "\24\25 Select   Enter Play   Q Quit" or "Enter:Play  Q:Quit",
        colors.white, colors.gray)
    end

    if t ~= term then t.setVisible(true) end
  end

  while true do
    draw()
    local ev, p1, p2, p3 = os.pullEvent()
    if #roms == 0 then
      if ev == "key" then return nil end
    elseif ev == "key" then
      if p1 == keys.up or p1 == keys.w then sel = sel > 1 and sel - 1 or #roms
      elseif p1 == keys.down or p1 == keys.s then sel = sel < #roms and sel + 1 or 1
      elseif p1 == keys.pageUp then sel = math.max(1, sel - maxShow)
      elseif p1 == keys.pageDown then sel = math.min(#roms, sel + maxShow)
      elseif p1 == keys.home then sel = 1
      elseif p1 == keys["end"] then sel = #roms
      elseif p1 == keys.enter or p1 == keys.numPadEnter or p1 == keys.space then
        lastPicked = roms[sel].path
        return roms[sel]
      elseif p1 == keys.q or p1 == keys.backspace then return nil
      end
    elseif ev == "mouse_scroll" then
      sel = math.max(1, math.min(#roms, sel + p1))
    elseif ev == "mouse_click" and p1 == 1 then
      if p3 >= listTop and p3 < listTop + maxShow then
        local idx = top + (p3 - listTop)
        if roms[idx] then
          if sel == idx then
            lastPicked = roms[idx].path
            return roms[idx]
          end
          sel = idx
        end
      end
    end
  end
end

local function runEmulator(rom)
  local speed = DEFAULT_SPEED
  -- настройки этой игры; чего в них нет, берётся по умолчанию
  local romKey = fs.combine("", rom.path or "")
  local own = type(romSettings[romKey]) == "table" and romSettings[romKey] or {}
  if type(own.speed) == "number" and own.speed >= 1 and own.speed <= 100 then
    speed = math.floor(own.speed)
  end
  for _, key in ipairs(SAVED_QUIRKS) do
    if type(own[key]) == "boolean" then
      QUIRKS[key] = own[key]
    else
      QUIRKS[key] = DEFAULT_QUIRKS[key]
    end
  end
  local RAM, V, stack = {}, {}, {}
  local ckeys, latchedKeys = {}, {}
  -- состояние FX0A: ждём ли клавишу, какую нажали, какую уже отпустили
  local waiting, waitKey, released = false, nil, nil
  local screen = {}
  local DT, ST, PC, I = 0, 0, 0x200, 0
  local displayDirty = true
  local drewSprite = false
  -- пока ST > 0, нота повторяется каждые BEEP_EVERY кадров (6 = 0.1 с)
  local BEEP_EVERY, beepFrames = 6, 0
  local lastRows = {}
  local sharpMode = true
  local toastMsg, toastUntil = nil, 0

  local function applyTheme()
    local theme = THEMES[themeIdx]
    for i, color in ipairs(PAL) do
      if term.setPaletteColor then term.setPaletteColor(color, theme[i + 1]) end
    end
  end
  applyTheme()

  local function clearDisplay()
    screen = {}
    displayDirty = true
  end

  local function loadRom()
    ckeys, latchedKeys = {}, {}
    waiting, waitKey, released = false, nil, nil
    RAM, stack = {}, {}
    for i = 1, #FONT_SMALL do RAM[i] = FONT_SMALL[i] end
    DT, ST, PC, I = 0, 0, 0x200, 0
    V = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
    screen = {}
    if rom.path and fs.exists(rom.path) then
      local h = fs.open(rom.path, "rb")
      if h then
        local addr = 0x200
        local b = h.read()
        while b and addr < 4096 do
          RAM[addr + 1] = b
          b = h.read()
          addr = addr + 1
        end
        h.close()
      end
    end
    displayDirty = true
  end

  local function readByte(addr)
    return RAM[(addr % 4096) + 1] or 0
  end

  local function writeByte(addr, val)
    RAM[(addr % 4096) + 1] = val % 256
  end

  local function skipNext()
    PC = (PC + 2) % 65536
  end

  local function drawSprite(px, py, rows)
    local w, h = 64, 32
    V[16] = 0
    for j = 0, rows - 1 do
      local byte = readByte(I + j)
      for bit = 0, 7 do
        if px + bit < w and py + j < h and bitlib.band(byte, 2 ^ (7 - bit)) > 0 then
          local idx = (py + j) * w + px + bit + 1
          if screen[idx] then V[16] = 1 end
          screen[idx] = not screen[idx]
        end
      end
    end
    drewSprite = true
    displayDirty = true
  end

  local function doCycle()
    local opcode = readByte(PC) * 256 + readByte(PC + 1)
    local op1 = math.floor(opcode / 4096)
    local op2 = math.floor((opcode % 4096) / 256)
    local op3 = math.floor((opcode % 256) / 16)
    local op4 = opcode % 16
    local nnn = op2 * 256 + op3 * 16 + op4
    local kk = op3 * 16 + op4
    local x, y = op2 + 1, op3 + 1

    if op1 == 0 then
      if opcode == 0x00E0 then clearDisplay()
      elseif opcode == 0x00EE then
        if #stack > 0 then PC = (stack[#stack] - 2) % 65536; stack[#stack] = nil end
      end
    elseif op1 == 1 then
      PC = (nnn - 2) % 65536
    elseif op1 == 2 then
      stack[#stack + 1] = (PC + 2) % 65536
      PC = (nnn - 2) % 65536
    elseif op1 == 3 then
      if V[x] == kk then skipNext() end
    elseif op1 == 4 then
      if V[x] ~= kk then skipNext() end
    elseif op1 == 5 and op4 == 0 then
      if V[x] == V[y] then skipNext() end
    elseif op1 == 6 then
      V[x] = kk
    elseif op1 == 7 then
      V[x] = (V[x] + kk) % 256
    elseif op1 == 8 then
      if op4 == 0 then V[x] = V[y]
      elseif op4 == 1 then V[x] = bitlib.bor(V[x], V[y]); V[16] = 0
      elseif op4 == 2 then V[x] = bitlib.band(V[x], V[y]); V[16] = 0
      elseif op4 == 3 then V[x] = bitlib.bxor(V[x], V[y]); V[16] = 0
      elseif op4 == 4 then
        local sum = V[x] + V[y]
        V[x] = sum % 256
        V[16] = sum > 255 and 1 or 0
      elseif op4 == 5 then
        local diff = V[x] - V[y]
        V[x] = diff % 256
        V[16] = diff < 0 and 0 or 1
      elseif op4 == 6 then
        local src = QUIRKS.shiftVY and V[y] or V[x]
        local flag = src % 2
        V[x] = math.floor(src / 2)
        V[16] = flag
      elseif op4 == 7 then
        local diff = V[y] - V[x]
        V[x] = diff % 256
        V[16] = diff < 0 and 0 or 1
      elseif op4 == 0xE then
        local src = QUIRKS.shiftVY and V[y] or V[x]
        local flag = math.floor(src / 128)
        V[x] = (src * 2) % 256
        V[16] = flag
      end
    elseif op1 == 9 and op4 == 0 then
      if V[x] ~= V[y] then skipNext() end
    elseif op1 == 0xA then
      I = nnn
    elseif op1 == 0xB then
      PC = (nnn + V[1] - 2) % 65536
    elseif op1 == 0xC then
      V[x] = bitlib.band(math.floor(math.random() * 256), kk)
    elseif op1 == 0xD then
      drawSprite(V[x] % 64, V[y] % 32, op4)
    elseif op1 == 0xE and op3 == 9 and op4 == 0xE then
      if ckeys[V[x] + 1] or latchedKeys[V[x] + 1] then skipNext() end
    elseif op1 == 0xE and op3 == 0xA and op4 == 1 then
      if not ckeys[V[x] + 1] and not latchedKeys[V[x] + 1] then skipNext() end
    elseif op1 == 0xF then
      if op3 == 0 and op4 == 7 then
        V[x] = DT
      elseif op3 == 0 and op4 == 0xA then
        -- как на COSMAC VIP: клавиша засчитывается, когда её отпустили
        if released then
          V[x] = released
          waiting, waitKey, released = false, nil, nil
        else
          waiting = true
          PC = (PC - 2) % 65536
        end
      elseif op3 == 1 and op4 == 5 then
        DT = V[x]
      elseif op3 == 1 and op4 == 8 then
        -- если звук уже идёт, ритм не сбиваем и лишних нот не добавляем
        if ST == 0 and V[x] > 0 then
          playTone()
          beepFrames = 0
        end
        ST = V[x]
      elseif op3 == 1 and op4 == 0xE then
        local sum = I + V[x]
        I = sum % 65536
        if QUIRKS.addIFlag then V[16] = sum > 0xFFF and 1 or 0 end
      elseif op3 == 2 and op4 == 9 then
        I = (V[x] % 16) * 5
      elseif op3 == 3 and op4 == 3 then
        writeByte(I, math.floor(V[x] / 100))
        writeByte(I + 1, math.floor((V[x] % 100) / 10))
        writeByte(I + 2, V[x] % 10)
      elseif op3 == 5 and op4 == 5 then
        for i = 0, op2 do writeByte(I + i, V[i + 1]) end
        if QUIRKS.incI then I = (I + op2 + 1) % 65536 end
      elseif op3 == 6 and op4 == 5 then
        for i = 0, op2 do V[i + 1] = readByte(I + i) end
        if QUIRKS.incI then I = (I + op2 + 1) % 65536 end
      end
    end
    PC = (PC + 2) % 65536
  end

  local function doFrame()
    for _ = 1, speed do
      drewSprite = false
      doCycle()
      if drewSprite and QUIRKS.dispWait then break end
    end
    if DT > 0 then DT = DT - 1 end
    if ST > 0 then
      ST = ST - 1
      beepFrames = beepFrames + 1
      if ST > 0 and beepFrames >= BEEP_EVERY then
        playTone()
        beepFrames = 0
      end
    end
  end

  loadRom()
  local running = true
  local screenTimer = os.startTimer(0.05)
  local sw, sh = term.getSize()

  local uiDirty = true

  local function clearScreen()
    local pal = PAL
    term.setTextColor(pal[2])
    term.setBackgroundColor(pal[1])
    term.clear()
    lastRows = {}
    displayDirty = true
    uiDirty = true
  end
  clearScreen()
  local msgShown = false
  local title = (rom.name or "Game"):gsub("%.[^%.]+$", "")

  local function hasBars()
    return sh >= 13
  end

  local function toast(text)
    toastMsg, toastUntil, uiDirty = text, os.clock() + 1.8, true
  end

  -- speed = команд за кадр 60 Гц; за тик таймера проходит 3 кадра, тиков 20 в секунду
  local function rateText()
    return speed .. "/frame " .. (speed * 60) .. "/s"
  end

  local function saveRom()
    local entry = { speed = speed }
    for _, key in ipairs(SAVED_QUIRKS) do entry[key] = QUIRKS[key] end
    romSettings[romKey] = entry
    if not saveConfig() then toast("Settings not saved") end
  end

  local function drawBars()
    if not hasBars() then return end
    fillLine(1, colors.blue)
    put(2, 1, title:sub(1, math.max(1, sw - #rateText() - 4)), colors.white, colors.blue)
    put(math.max(1, sw - #rateText()), 1, rateText(), colors.lightBlue, colors.blue)
    fillLine(sh, colors.gray)
    if toastMsg then
      centerText(sh, toastMsg, colors.yellow, colors.gray)
    else
      centerText(sh, sw >= 40 and "H Help   P Pause   Tab Games   Bksp Quit"
        or "H:Help P:Pause Tab:List", colors.white, colors.gray)
    end
  end

  -- окошко по центру для паузы и конца игры
  local function drawBox(head, line)
    local bw = math.min(sw, 28)
    local x = math.floor((sw - bw) / 2) + 1
    local y = math.max(1, math.floor(sh / 2) - 2)
    local function row(dy, text, fg, bg)
      text = text:sub(1, bw)
      local pad = math.floor((bw - #text) / 2)
      put(x, y + dy, string.rep(" ", pad) .. text .. string.rep(" ", bw - #text - pad), fg, bg)
    end
    row(0, head, colors.white, colors.blue)
    row(1, "", colors.white, colors.gray)
    row(2, line, colors.white, colors.gray)
    row(3, "Tab: game list", colors.lightGray, colors.gray)
    row(4, "", colors.white, colors.gray)
  end

  local function renderTo(tw, th, useSharp, oy)
    oy = oy or 0
    local pal = PAL
    local hexPal = {
      [0] = colorToHex[pal[1]],
      [1] = colorToHex[pal[2]],
    }
    local vw = 64
    local vh = 32
    local cw, ch, sx, sy
    -- если 1:1 не помещается на экран, масштабируем, а не обрезаем
    if math.ceil(vw / 2) > tw or math.ceil(vh / 3) > th then useSharp = false end
    if useSharp then
      cw = math.min(tw, math.ceil(vw / 2))
      ch = math.min(th, math.ceil(vh / 3))
      sx = math.max(1, math.floor((tw - cw) / 2) + 1)
      sy = math.max(1, math.floor((th - ch) / 2) + 1)
    else
      cw, ch, sx, sy = tw, th, 1, 1
    end
    local scaleX = useSharp and 1 or (vw / (cw * 2))
    local scaleY = useSharp and 1 or (vh / (ch * 3))
    local downX = scaleX > 1
    local downY = scaleY > 1

    local function sample(px, py)
      if useSharp and (px >= vw or py >= vh) then return hexPal[0] end
      if downX or downY then
        local x0 = math.min(vw - 1, math.floor(px * scaleX))
        local y0 = math.min(vh - 1, math.floor(py * scaleY))
        local x1 = math.min(vw - 1, math.max(x0, math.floor((px + 1) * scaleX) - 1))
        local y1 = math.min(vh - 1, math.max(y0, math.floor((py + 1) * scaleY) - 1))
        local best = 0
        for y = y0, y1 do
          local rowOff = y * vw
          for x = x0, x1 do
            local idx = rowOff + x + 1
            local v = (screen[idx] and 1 or 0)
            if v > best then best = v end
          end
        end
        return hexPal[best]
      end
      local x = math.min(vw - 1, math.floor((px + 0.5) * scaleX))
      local y = math.min(vh - 1, math.floor((py + 0.5) * scaleY))
      local idx = y * vw + x + 1
      local v = (screen[idx] and 1 or 0)
      return hexPal[v]
    end

    for cy = 0, ch - 1 do
      local chs, fgs, bgs = {}, {}, {}
      for cx = 0, cw - 1 do
        local p, cnt = {}, {}
        local baseX, baseY = cx * 2, cy * 3
        for i = 0, 5 do
          local v = sample(baseX + (i % 2), baseY + math.floor(i / 2))
          p[i + 1] = v
          cnt[v] = (cnt[v] or 0) + 1
        end
        local first, second
        for i = 1, 6 do
          local v = p[i]
          if not first or cnt[v] > cnt[first] then
            if v ~= first then second = first; first = v end
          elseif v ~= first and (not second or cnt[v] > cnt[second]) then
            second = v
          end
        end
        for i = 1, 6 do
          if p[i] ~= first and p[i] ~= second then p[i] = first end
        end
        local bg, fg, bits = p[6], p[6], 0
        for i = 1, 5 do
          if p[i] ~= bg then fg = p[i]; bits = bits + 2 ^ (i - 1) end
        end
        chs[cx + 1] = string.char(128 + bits)
        fgs[cx + 1] = fg
        bgs[cx + 1] = bg
      end
      local rowStr = table.concat(chs)
      local fgStr = table.concat(fgs)
      local bgStr = table.concat(bgs)
      local rowKey = rowStr .. fgStr .. bgStr
      if lastRows[cy] ~= rowKey then
        lastRows[cy] = rowKey
        term.setCursorPos(sx, sy + cy + oy)
        term.blit(rowStr, fgStr, bgStr)
      end
    end
  end

  local function renderDisplay()
    local bars = hasBars()
    renderTo(sw, bars and sh - 2 or sh, sharpMode, bars and 1 or 0)
  end

  while true do
    local ev = { os.pullEventRaw() }
    if ev[1] == "terminate" then
      return "quit"
    elseif ev[1] == "term_resize" then
      sw, sh = term.getSize()
      clearScreen()
    elseif ev[1] == "key" then
      local k = ev[2]
      if k == keys.backspace then return "quit"
      elseif k == keys.tab then return "roms"
      elseif k == keys.h then
        drawHelp()
        repeat
          local _, _, held = os.pullEvent("key")
        until not held
        ckeys, latchedKeys = {}, {} -- key_up мог потеряться в справке
        waitKey, released = nil, nil
        sw, sh = term.getSize() -- и term_resize тоже
        clearScreen()
        screenTimer = os.startTimer(0.05)
      elseif k == keys.enter then loadRom(); clearScreen()
      elseif k == keys.p then running = not running; displayDirty = true
      elseif k == keys.leftBracket then if speed > 3 then speed = speed - 3 end
        toast(rateText())
        saveRom()
      elseif k == keys.rightBracket then speed = math.min(100, speed + 3)
        toast(rateText())
        saveRom()
      elseif k == keys.f1 then
        themeIdx = themeIdx % #THEMES + 1
        applyTheme()
        clearScreen()
        toast("Theme: " .. THEMES[themeIdx][1])
        if not saveConfig() then toast("Settings not saved") end
      elseif k == keys.f2 then
        QUIRKS.shiftVY = not QUIRKS.shiftVY
        toast(QUIRKS.shiftVY and "Shift: VY (classic)" or "Shift: VX (modern)")
        saveRom()
      elseif k == keys.f4 then
        QUIRKS.incI = not QUIRKS.incI
        toast(QUIRKS.incI and "FX55/65: I moves (classic)" or "FX55/65: I stays (modern)")
        saveRom()
      elseif k == keys.f5 then
        QUIRKS.dispWait = not QUIRKS.dispWait
        toast(QUIRKS.dispWait and "Display wait: on (classic)" or "Display wait: off")
        saveRom()
      elseif k == keys.f3 then
        sharpMode = not sharpMode
        clearScreen()
        toast(sharpMode and "Sharp picture" or "Stretched picture")
      end
      local c8 = keyToChip8[k]
      if c8 ~= nil then
        ckeys[c8 + 1] = true
        latchedKeys[c8 + 1] = 1
        if waiting and running and not waitKey and not ev[3] then waitKey = c8 end
      end
    elseif ev[1] == "key_up" then
      local c8 = keyToChip8[ev[2]]
      if c8 ~= nil then
        ckeys[c8 + 1] = false
        if waiting and c8 == waitKey then released = c8 end
      end
    elseif ev[1] == "timer" and ev[2] == screenTimer then
      screenTimer = os.startTimer(0.05)
      if running then
        for _ = 1, 3 do
          doFrame()
        end
        for lk, lv in pairs(latchedKeys) do
          if lv <= 1 then latchedKeys[lk] = nil else latchedKeys[lk] = lv - 1 end
        end
      end
      if displayDirty then
        displayDirty = false
        renderDisplay()
      end
      if toastMsg and os.clock() >= toastUntil then
        toastMsg, uiDirty = nil, true
      end
      if msgShown and running then
        msgShown = false
        clearScreen()
        displayDirty = false
        renderDisplay()
      end
      if uiDirty then
        uiDirty = false
        drawBars()
      end
      if not running then
        drawBox("Paused", "P: continue")
        msgShown = true
      end
    end
  end
end

-- после игры возвращаем компьютеру его обычные цвета
local function playRom(rom)
  local saved = {}
  if term.getPaletteColor then
    for _, color in ipairs(PAL) do
      saved[color] = { term.getPaletteColor(color) }
    end
  end
  local ok, result = pcall(runEmulator, rom)
  for color, rgb in pairs(saved) do
    pcall(term.setPaletteColor, color, rgb[1], rgb[2], rgb[3])
  end
  if not ok then error(result, 0) end
  return result
end

local res
if args[1] then
  local path = shell.resolve(args[1])
  if not fs.exists(path) then error("ROM file not found: " .. path, 0) end
  res = playRom({ name = fs.getName(path), path = path })
end
while res ~= "quit" do
  local chosen = pickRomUI(scanRoms())
  if not chosen then break end
  res = playRom(chosen)
end

-- забираем событие char от клавиши выхода, чтобы буква не попала в консоль
os.queueEvent("chip8_exit")
os.pullEvent("chip8_exit")

term.setTextColor(colors.white)
term.setBackgroundColor(colors.black)
term.clear()
term.setCursorPos(1, 1)
