-- Новогодняя открытка 2027 для CC: Tweaked
-- Нужен pixelbox_lite.lua в той же папке.
-- Стрелки влево/вправо - сменить сцену, Q - выход
-- пробел / клик / касание монитора - салют (у Санты - подарок)

local pixelbox = require("pixelbox_lite")

-- ===== настройки =====
local TITLE = "HAPPY NEW YEAR"
local YEAR  = "2027"
local SOUND = true      -- звуки салюта, если есть динамик
local FPS   = 10
local MUSIC = "music.dfpwm"   -- музыка (играет по кругу)
local VOLUME = 1.0            -- громкость музыки, 0..3

-- ===== экран =====
local screen = term.current()
local monitor = peripheral.find("monitor")
if monitor then
    monitor.setTextScale(0.5)
    screen = monitor
end
if not screen.isColor() then error("Нужен Advanced компьютер или монитор", 0) end

-- первый динамик играет музыку, второй (если есть) - салюты
local speakers = { peripheral.find("speaker") }
local musicSpeaker = speakers[1]
local fxSpeaker = SOUND and (speakers[2] or speakers[1]) or nil

-- ===== музыка =====
local dfpwm = require("cc.audio.dfpwm")
local musicPath = fs.combine(fs.getDir(shell.getRunningProgram()), MUSIC)
local musicFile, decoder, pending

-- подкидываем в динамик куски, пока он их принимает
local function feedMusic()
    if not musicSpeaker or not fs.exists(musicPath) then return end
    while true do
        if not pending then
            if not musicFile then
                musicFile = fs.open(musicPath, "rb")
                decoder = dfpwm.make_decoder()
            end
            local chunk = musicFile.read(8 * 1024)
            if chunk then
                pending = decoder(chunk)
            else -- конец трека: начинаем заново
                musicFile.close()
                musicFile = nil
                return feedMusic()
            end
        end
        if not musicSpeaker.playAudio(pending, VOLUME) then return end
        pending = nil
    end
end

local function stopMusic()
    if musicFile then musicFile.close() end
    if musicSpeaker then musicSpeaker.stop() end
end

-- ===== палитра =====
local palette = {
    [colors.black]     = 0x140f36, -- небо: верх
    [colors.green]     = 0x241448,
    [colors.brown]     = 0x40174f,
    [colors.red]       = 0x631f59, -- небо: горизонт
    [colors.gray]      = 0x1b1747, -- ближние дома
    [colors.lightGray] = 0x32297a, -- дальние дома
    [colors.cyan]      = 0x4c3f9e, -- края крыш
    [colors.white]     = 0xfff6e0,
    [colors.yellow]    = 0xffe27a,
    [colors.orange]    = 0xf5a14e,
    [colors.magenta]   = 0xff6fb5,
    [colors.lightBlue] = 0x6fd3ff,
    [colors.lime]      = 0x7dff9a,
    [colors.pink]      = 0xff5566,
    [colors.purple]    = 0x8a5fd0,
    [colors.blue]      = 0x2f72d6,
}

local oldPalette = {}
for c in pairs(palette) do oldPalette[c] = { screen.getPaletteColour(c) } end

local W, H, win, box, canvas

-- ===== пиксельный шрифт 5x7 =====
local FONT = {
    A={"01110","10001","10001","11111","10001","10001","10001"},
    B={"11110","10001","10001","11110","10001","10001","11110"},
    C={"01110","10001","10000","10000","10000","10001","01110"},
    D={"11110","10001","10001","10001","10001","10001","11110"},
    E={"11111","10000","10000","11110","10000","10000","11111"},
    F={"11111","10000","10000","11110","10000","10000","10000"},
    G={"01110","10001","10000","10111","10001","10001","01110"},
    H={"10001","10001","10001","11111","10001","10001","10001"},
    I={"11111","00100","00100","00100","00100","00100","11111"},
    J={"00111","00010","00010","00010","00010","10010","01100"},
    K={"10001","10010","10100","11000","10100","10010","10001"},
    L={"10000","10000","10000","10000","10000","10000","11111"},
    M={"10001","11011","10101","10101","10001","10001","10001"},
    N={"10001","11001","11001","10101","10011","10011","10001"},
    O={"01110","10001","10001","10001","10001","10001","01110"},
    P={"11110","10001","10001","11110","10000","10000","10000"},
    Q={"01110","10001","10001","10001","10101","10010","01101"},
    R={"11110","10001","10001","11110","10100","10010","10001"},
    S={"01111","10000","10000","01110","00001","00001","11110"},
    T={"11111","00100","00100","00100","00100","00100","00100"},
    U={"10001","10001","10001","10001","10001","10001","01110"},
    V={"10001","10001","10001","10001","10001","01010","00100"},
    W={"10001","10001","10001","10101","10101","11011","10001"},
    X={"10001","10001","01010","00100","01010","10001","10001"},
    Y={"10001","10001","01010","00100","00100","00100","00100"},
    Z={"11111","00001","00010","00100","01000","10000","11111"},
    ["0"]={"01110","10001","10011","10101","11001","10001","01110"},
    ["1"]={"00100","01100","00100","00100","00100","00100","01110"},
    ["2"]={"01110","10001","00001","00110","01000","10000","11111"},
    ["3"]={"11110","00001","00001","01110","00001","00001","11110"},
    ["4"]={"00010","00110","01010","10010","11111","00010","00010"},
    ["5"]={"11111","10000","11110","00001","00001","10001","01110"},
    ["6"]={"01110","10000","10000","11110","10001","10001","01110"},
    ["7"]={"11111","00001","00010","00100","01000","01000","01000"},
    ["8"]={"01110","10001","10001","01110","10001","10001","01110"},
    ["9"]={"01110","10001","10001","01111","00001","00001","01110"},
    ["!"]={"00100","00100","00100","00100","00100","00000","00100"},
}

-- ===== рисование =====
local floor, random, sin, cos, pi = math.floor, math.random, math.sin, math.cos, math.pi

local function px(x, y, c)
    x, y = floor(x), floor(y)
    if x >= 1 and x <= W and y >= 1 and y <= H then canvas[y][x] = c end
end

local function rect(x, y, w, h, c)
    for j = 0, h - 1 do
        for i = 0, w - 1 do px(x + i, y + j, c) end
    end
end

local function textWidth(s, k) return (#s * 6 - 1) * k end

local function drawText(s, x, y, k, colorList, bob, t)
    for n = 1, #s do
        local glyph = FONT[s:sub(n, n)]
        local color = colorList[(n - 1) % #colorList + 1]
        local dy = bob and floor(sin(t * 3 + n * 0.9) * 1.4 + 0.5) or 0
        if glyph then
            for row = 1, 7 do
                for col = 1, 5 do
                    if glyph[row]:sub(col, col) == "1" then
                        rect(x + (n - 1) * 6 * k + (col - 1) * k, y + (row - 1) * k + dy, k, k, color)
                    end
                end
            end
        end
    end
end

-- ===== сцена =====
local stars, clouds, backCity, frontCity, snow
local rockets, sparks = {}, {}
local groundY

local function makeCity(minH, maxH, minW, maxW)
    local list, x = {}, 1
    while x <= W do
        local w = random(minW, maxW)
        local h = random(minH, maxH)
        local b = { x = x, w = w, h = h, windows = {}, antenna = random() < 0.3 }
        for wy = 3, h - 2, 3 do
            for wx = 1, w - 3, 2 do
                if random() < 0.38 then
                    b.windows[#b.windows + 1] = { wx, wy, random() < 0.6 and colors.orange or colors.yellow }
                end
            end
        end
        list[#list + 1] = b
        x = x + w + random(0, 1)
    end
    return list
end

local function setup()
    local tw, th = screen.getSize()
    win = window.create(screen, 1, 1, tw, th, true)
    for c, hex in pairs(palette) do win.setPaletteColour(c, hex) end
    box = pixelbox.new(win, colors.black)
    canvas, W, H = box.canvas, box.width, box.height
    groundY = H - math.max(5, floor(H * 0.1))

    stars = {}
    for i = 1, floor(W * H / 170) do
        stars[i] = { x = random(1, W), y = random(1, floor(H * 0.7)), p = random() * 6 }
    end
    clouds = {}
    for i = 1, 4 do
        clouds[i] = { x = random(1, W), y = random(2, floor(H * 0.45)),
                      w = random(6, math.max(7, floor(W / 9))), v = 0.08 + random() * 0.15 }
    end
    snow = {}
    for i = 1, floor(W / 12) do
        snow[i] = { x = random(1, W), y = random(1, H), v = 0.2 + random() * 0.4, p = random() * 6 }
    end
    backCity  = makeCity(floor(H * 0.20), floor(H * 0.38), 7, 12)
    frontCity = makeCity(floor(H * 0.11), floor(H * 0.27), 8, 13)
    rockets, sparks = {}, {}
end

local function drawSky()
    local bands = { colors.black, colors.green, colors.brown, colors.red }
    local edges = { floor(H * 0.28), floor(H * 0.50), floor(H * 0.68), H + 10 }
    local b = 1
    for y = 1, H do
        while y > edges[b] do b = b + 1 end
        local row, color, nextColor = canvas[y], bands[b], bands[b + 1]
        local near = nextColor and edges[b] - y < 3
        for x = 1, W do
            row[x] = (near and (x + y) % 2 == 0 and x % 4 < 2) and nextColor or color
        end
    end
end

local function drawMoon(t)
    local r = math.max(4, floor(math.min(W, H * 1.6) * 0.065))
    local cx, cy = W - r - 3, r + 3
    if W >= 80 and W < 140 then cy = floor(H * 0.37) end -- чтобы не налезала на текст
    for y = -r, r do
        for x = -r, r do
            if x * x + y * y <= r * r + 1 then
                px(cx + x, cy + y, (x + y > r * 0.5) and colors.yellow or colors.white)
            end
        end
    end
    local d = math.max(1, floor(r / 4))
    rect(cx - d * 2, cy - d, d, d, colors.yellow)
    rect(cx + d, cy + d, d + 1, d, colors.orange)
    rect(cx, cy - d * 3, d, d, colors.yellow)
    -- "рассыпающийся" край, как на картинке
    for i = 1, r * 2 do
        local x = cx - r - 1 - (i * 7) % (r + 2)
        local y = cy - r + (i * 5) % (r * 2)
        if (i + floor(t * 2)) % 5 ~= 0 then px(x, y, i % 3 == 0 and colors.white or colors.yellow) end
    end
end

local function drawCity(city, body, edge, base, t)
    for n, b in ipairs(city) do
        local top = base - b.h
        rect(b.x, top, b.w - 1, H - top + 1, body)
        rect(b.x, top, b.w - 1, 1, edge)
        if b.antenna then
            local ax = b.x + floor(b.w / 2)
            rect(ax, top - 3, 1, 3, edge)
            if floor(t * 2 + n) % 2 == 0 then px(ax, top - 4, colors.pink) end
        end
        for i, w in ipairs(b.windows) do
            -- некоторые окна изредка гаснут
            if (floor(t * 0.7) + i * 13 + n * 7) % 17 ~= 0 then
                px(b.x + w[1], top + w[2], w[3])
            end
        end
    end
end

local HERO = {
    "....k....",
    "...kyk...",
    "..kkkkk..",
    "..sssss..",
    "..sgsgs..",
    "..sssss..",
    ".bbbwbbb.",
    "s.bbwbb.s",
    "..bbbbb..",
    "..ww.ww..",
}
local HERO_COLORS = {
    k = colors.pink, y = colors.yellow, s = colors.orange,
    g = colors.gray, b = colors.blue, w = colors.white,
}

local function drawHero(t)
    local x = floor((t * 5) % (W + 20)) - 10
    local y = groundY - #HERO
    local step = floor(t * 5) % 2
    for row, line in ipairs(HERO) do
        for col = 1, #line do
            local ch = line:sub(col, col)
            local dx, dy = 0, 0
            if row == #HERO and step == 1 then dx = col < 5 and 1 or -1 end
            -- машет рукой
            if row == 8 and col == 9 and floor(t * 3) % 2 == 0 then dy = -2 end
            if ch ~= "." then px(x + col + dx, y + row - 1 + dy, HERO_COLORS[ch]) end
        end
    end
end

-- ===== салюты =====
local FW_COLORS = {
    colors.pink, colors.yellow, colors.lightBlue,
    colors.lime, colors.magenta, colors.orange,
}

local function sound(name, volume, pitch)
    if fxSpeaker then pcall(fxSpeaker.playSound, name, volume, pitch) end
end

local function launch()
    if #rockets > 6 then return end
    rockets[#rockets + 1] = {
        x = random(floor(W * 0.08), floor(W * 0.92)),
        y = groundY - floor(H * 0.15),
        target = random(floor(H * 0.10), floor(H * 0.52)),
        v = math.max(1.5, H / 40),
        color = FW_COLORS[random(#FW_COLORS)],
    }
    sound("entity.firework_rocket.launch", 0.4, 1)
end

local function explode(r)
    local count = random(44, 64)
    local power = math.max(2.2, H / 28) * (0.8 + random() * 0.5)
    local ring = random() < 0.35
    local second = random() < 0.4 and FW_COLORS[random(#FW_COLORS)] or r.color
    for i = 1, count do
        local a = i / count * 2 * pi + random() * 0.2
        local p = ring and power or power * (0.3 + random() * 0.7)
        local life = random(15, 24)
        sparks[#sparks + 1] = {
            x = r.x, y = r.y, vx = cos(a) * p, vy = sin(a) * p,
            life = life, max = life, color = i % 2 == 0 and r.color or second,
        }
    end
    sound("entity.firework_rocket.blast", 0.8, 0.9 + random() * 0.3)
end

local function updateFireworks()
    for i = #rockets, 1, -1 do
        local r = rockets[i]
        r.y = r.y - r.v
        if r.y <= r.target then
            explode(r)
            table.remove(rockets, i)
        end
    end
    for i = #sparks, 1, -1 do
        local s = sparks[i]
        s.ox, s.oy = s.x, s.y
        s.x, s.y = s.x + s.vx, s.y + s.vy
        s.vx, s.vy = s.vx * 0.86, s.vy * 0.86 + 0.09
        s.life = s.life - 1
        if s.life <= 0 then table.remove(sparks, i) end
    end
end

local function drawFireworks()
    for _, r in ipairs(rockets) do
        px(r.x, r.y, colors.white)
        px(r.x, r.y + 1, colors.yellow)
        px(r.x, r.y + 2, colors.orange)
        px(r.x, r.y + 4, colors.red)
    end
    for _, s in ipairs(sparks) do
        local k = s.life / s.max
        local color = s.color
        if k > 0.85 then color = colors.white
        elseif k < 0.25 then color = colors.purple end
        if k > 0.3 or random() < 0.6 then -- мерцание перед угасанием
            px(s.x, s.y, color)
            if k > 0.4 and s.ox then px((s.x + s.ox) / 2, (s.y + s.oy) / 2, color)
                px(s.ox, s.oy, color)
            end
        end
    end
end

-- ===== надписи =====
local function drawTitle(t)
    local k = math.max(1, math.min(floor(W / 100), floor(H / 70)))
    local lines = { TITLE }
    if textWidth(TITLE, k) > W - 2 then lines = { "HAPPY", "NEW YEAR" } end

    local y = math.max(3, floor(H * 0.07))
    for _, line in ipairs(lines) do
        local x = floor((W - textWidth(line, k)) / 2) + 1
        drawText(line, x, y, k, { colors.white })
        y = y + 8 * k + 1
    end

    local big = math.max(1, math.min(floor(W / 48), floor(H / 28)))
    if W >= 48 and H >= 50 then big = math.max(2, big) end
    local gap = #YEAR * 6 - 1
    local x = floor((W - gap * big) / 2) + 1
    drawText(YEAR, x, y + 2, big,
        { colors.yellow, colors.magenta, colors.lightBlue, colors.lime }, true, t)
end

-- ===== сцена 2: Санта над крышами =====
local santaPalette = {
    [colors.black]=0x7ebbda, [colors.green]=0x90c8e0, [colors.brown]=0xa8d6e8, [colors.red]=0xc3e4f0,
    [colors.gray]=0x56719b, [colors.lightGray]=0x7595bc, [colors.cyan]=0xa8c3dc,
    [colors.white]=0xffffff, [colors.lightBlue]=0xe2f1fa, [colors.yellow]=0xffe27a,
    [colors.orange]=0xf2b184, [colors.magenta]=0x55291c, [colors.purple]=0xab5a2e,
    [colors.pink]=0xd62530, [colors.lime]=0x2f7d55, [colors.blue]=0x3f62a8,
}
local SPRITE_COLORS = {
    r=colors.pink, w=colors.white, s=colors.orange, k=colors.magenta,
    b=colors.purple, u=colors.blue, y=colors.yellow,
}
local SLEIGH = {
    "..........rr..........",
    ".........rrrr.........",
    "........wwwwww........",
    "..uu....sksks.........",
    ".uuuu...wwwww.........",
    "uuuuuu.rrwwwrrss......",
    "uuuuuurrrrwrrr......yy",
    "ywwwwwwwwwwwwwwwwwwy.y",
    ".rrrrrrrrrrrrrrrrrr.y.",
    ".rrryrrrrryrrrrryrrry.",
    "..rrrrrrrrrrrrrrrrry..",
    "....k..........k......",
    ".kkkkkkkkkkkkkkkkkkk..",
}
local DEER = {
    { -- ноги вразлёт
        "........k.k.k.",
        "........kkkkk.",
        "..........k...",
        ".........bbb..",
        ".........bkbb.",
        "b.......bbbbbb",
        "bbbbbbbbbb....",
        ".bbbbbbbbb....",
        ".bbbwwwbbb....",
        "bb.......bb...",
        "b.........bb..",
        "k..........k..",
    },
    { -- ноги под собой
        "........k.k.k.",
        "........kkkkk.",
        "..........k...",
        ".........bbb..",
        ".........bkbb.",
        "b.......bbbbbb",
        "bbbbbbbbbb....",
        ".bbbbbbbbb....",
        ".bbbwwwbbb....",
        "..bb...bb.....",
        "...bb.bb......",
        "....k.k.......",
    },
}

local houses, gifts, flakes = {}, {}, {}
local sleighX, sleighY = 0, 0

local function sprite(data, x, y)
    for row = 1, #data do
        local line = data[row]
        for col = 1, #line do
            local c = SPRITE_COLORS[line:sub(col, col)]
            if c then px(x + col - 1, y + row - 1, c) end
        end
    end
end

local function line(x1, y1, x2, y2, c)
    local n = math.max(math.abs(x2 - x1), math.abs(y2 - y1), 1)
    for i = 0, n do px(x1 + (x2 - x1) * i / n + 0.5, y1 + (y2 - y1) * i / n + 0.5, c) end
end

local function setupSanta()
    houses, gifts, flakes = {}, {}, {}
    local x = -3
    while x <= W do
        local w = random(17, 27)
        houses[#houses + 1] = {
            x = x, w = w,
            wall = random(math.max(6, floor(H * 0.14)), math.max(9, floor(H * 0.26))),
            roof = floor(w * (0.3 + random() * 0.15)),
            color = (#houses % 2 == 0) and colors.gray or colors.lightGray,
            chimney = random() < 0.7,
        }
        x = x + w - random(0, 3)
    end
    for i = 1, floor(W * H / 130) do
        flakes[i] = { x = random(1, W), y = random(1, H), v = 0.25 + random() * 0.6, p = random() * 6 }
    end
    sleighX = 2
end

local function dropGift()
    if #gifts > 8 then return end
    local colorsList = { colors.pink, colors.lime, colors.blue }
    gifts[#gifts + 1] = { x = sleighX + 8, y = sleighY + 13, v = 0.4,
                          color = colorsList[random(#colorsList)] }
end

local function drawHouse(h, t)
    local top = H - h.wall
    local other = h.color == colors.gray and colors.lightGray or colors.gray
    if h.chimney then
        local cx = h.x + floor(h.w * 0.7)
        local cy = top - h.roof - 1
        for i = 1, 6 do -- дым
            local k = (i * 3 + t * 5) % 18
            local sx = cx + 1 + floor(sin(k * 0.45 + h.x) * 2 + k * 0.15)
            rect(sx, cy - 3 - floor(k), k > 9 and 3 or 2, 2, k > 12 and colors.lightBlue or colors.white)
        end
        rect(cx, cy, 4, h.roof, other)
        rect(cx - 1, cy - 1, 6, 2, colors.white)
    end
    rect(h.x, top, h.w, h.wall, h.color)
    for i = 0, h.roof do -- двускатная крыша в снегу
        local half = floor((h.w / 2 + 1) * i / h.roof)
        local mid = h.x + floor(h.w / 2)
        local y = top - h.roof + i
        rect(mid - half, y, half * 2 + 1, 1, (i % 3 == 2) and colors.cyan or colors.lightBlue)
        rect(mid - half, y, 2, 2, colors.white)
        rect(mid + half - 1, y, 2, 2, colors.white)
    end
    for wx = h.x + 3, h.x + h.w - 5, 6 do
        local lit = (floor(t * 0.4) + wx) % 5 ~= 0
        rect(wx, top + 2, 2, 3, lit and colors.yellow or other)
    end
end

local function drawSanta(t)
    local bands = { colors.black, colors.green, colors.brown, colors.red }
    for y = 1, H do
        local b = math.min(4, floor((y - 1) / H * 5.2) + 1)
        local nextB = math.min(4, floor((y + 2) / H * 5.2) + 1)
        for x = 1, W do
            canvas[y][x] = ((x + y) % 2 == 0 and x % 4 < 2) and bands[nextB] or bands[b]
        end
    end
    for _, h in ipairs(houses) do drawHouse(h, t) end

    -- упряжка
    local count = W >= 90 and 3 or 2
    local length = 22 + count * 17
    sleighX = sleighX + 0.8
    if sleighX > W + 4 then sleighX = -length end
    local x = floor(sleighX)
    sleighY = floor(H * 0.16 + sin(t * 1.6) * 3)
    local lastX, lastY = x + 14, sleighY + 6
    for i = 1, count do
        local dx = x + 26 + (i - 1) * 17
        local dy = sleighY + floor(sin(t * 4 - i * 1.2) * 2 + 0.5)
        line(lastX, lastY, dx + 7, dy + 7, colors.magenta)
        sprite(DEER[(floor(t * 4) + i) % 2 + 1], dx, dy)
        if i == count then rect(dx + 14, dy + 5, 1, 1, colors.pink) end -- красный нос
        lastX, lastY = dx + 7, dy + 7
    end
    sprite(SLEIGH, x, sleighY)
    for i = 1, 14 do -- волшебный след
        local tx = x - i * 2
        local ty = sleighY + 10 + floor(sin(t * 6 + i) * 2)
        if (i + floor(t * 8)) % 3 ~= 0 then px(tx, ty, i % 2 == 0 and colors.yellow or colors.white) end
    end

    for i = #gifts, 1, -1 do -- подарки на парашютах
        local g = gifts[i]
        g.y = g.y + g.v
        local gx, gy = floor(g.x + sin(t * 3 + i) * 2), floor(g.y)
        rect(gx - 1, gy - 6, 6, 1, colors.white)
        rect(gx - 2, gy - 5, 8, 1, colors.pink)
        line(gx - 2, gy - 4, gx, gy - 1, colors.magenta)
        line(gx + 5, gy - 4, gx + 3, gy - 1, colors.magenta)
        rect(gx, gy, 4, 4, g.color)
        rect(gx + 1, gy, 1, 4, colors.yellow)
        rect(gx, gy + 1, 4, 1, colors.yellow)
        if gy > H then table.remove(gifts, i) end
    end

    for _, f in ipairs(flakes) do
        f.y = f.y + f.v
        if f.y > H then f.y, f.x = 1, random(1, W) end
        px(f.x + sin(t + f.p) * 2, f.y, colors.white)
    end
end



local scene = 1

local function applyPalette()
    for c, hex in pairs(scene == 1 and palette or santaPalette) do win.setPaletteColour(c, hex) end
end

-- ===== кадр =====
local function present()
    win.setVisible(false)
    box:render()
    win.setVisible(true)
end

local function frame(t)
    if scene == 2 then
        drawSanta(t)
        return present()
    end
    drawSky()
    for _, s in ipairs(stars) do
        if sin(t * 2 + s.p * 3) > -0.5 then
            px(s.x, s.y, sin(t + s.p) > 0.7 and colors.lightBlue or colors.white)
        end
    end
    drawMoon(t)
    for _, c in ipairs(clouds) do
        c.x = c.x + c.v
        if c.x > W + 4 then c.x = -c.w end
        rect(c.x, c.y, c.w, 2, colors.purple)
        rect(c.x + 3, c.y + 2, c.w, 1, colors.purple)
    end

    drawFireworks()
    drawCity(backCity, colors.lightGray, colors.cyan, groundY - floor(H * 0.04), t)
    drawCity(frontCity, colors.gray, colors.lightGray, groundY, t)

    rect(1, groundY, W, H - groundY + 1, colors.gray)
    rect(1, groundY, W, 1, colors.cyan)
    local road = groundY + floor((H - groundY) / 2) + 1
    for x = 1, W do
        if x % 10 < 5 then px(x, road, colors.lightGray) end
    end
    drawHero(t)

    drawTitle(t)

    for _, f in ipairs(snow) do
        f.y = f.y + f.v
        if f.y > H then f.y, f.x = 1, random(1, W) end
        px(f.x + sin(t + f.p) * 1.5, f.y, colors.white)
    end

    present()
end

-- ===== главный цикл =====
local function main()
    setup()
    setupSanta()
    feedMusic()
    local t, nextLaunch = 0, 0.3
    local timer = os.startTimer(0)
    while true do
        local event, a = os.pullEventRaw()
        if event == "timer" and a == timer then
            t = t + 1 / FPS
            if scene == 1 and t >= nextLaunch then
                launch()
                if random() < 0.25 then launch() end
                nextLaunch = t + 0.4 + random() * 0.9
            end
            if scene == 1 then updateFireworks() end
            frame(t)
            timer = os.startTimer(1 / FPS)
        elseif event == "speaker_audio_empty" then
            feedMusic()
        elseif event == "key" and a == keys.q or event == "terminate" then
            break
        elseif (event == "key" and a == keys.space)
            or event == "mouse_click" or event == "monitor_touch" then
            if scene == 1 then launch() else dropGift() end
        elseif event == "key" and (a == keys.left or a == keys.right) then
            scene = scene % 2 + 1
            applyPalette()
        elseif event == "term_resize" or event == "monitor_resize" then
            setup()
            setupSanta()
                    applyPalette()
        end
    end
end

local ok, err = pcall(main)
stopMusic()

-- вернуть всё как было
for c, rgb in pairs(oldPalette) do screen.setPaletteColour(c, table.unpack(rgb)) end
screen.setBackgroundColor(colors.black)
screen.setTextColor(colors.white)
screen.clear()
screen.setCursorPos(1, 1)
if not ok then error(err, 0) end
