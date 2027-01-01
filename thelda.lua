-- The Legend of Thelda (DEMO) 0.3.2, автор оригинала: PanduhBeer (Thumby)
-- Порт для CC: Tweaked. Стрелки/WASD: ходить, Space/Z: A, X/Shift: B,
-- A+B+вверх: меню паузы, Q: выход

-- ===== мини-Python =====
local unpack = table.unpack or unpack
local floor = math.floor
local LIST, DICT = {}, {}
local function L(t) return setmetatable(t, LIST) end
local function D(t) return setmetatable(t, DICT) end
local function BA(t) local r = {} if t then for i = 1, #t do r[i] = t[i] end end return L(r) end
LIST.__index = {
  append = function(l, v) l[#l+1] = v end,
  index = function(l, v) for i = 1, #l do if l[i] == v then return i-1 end end error("ValueError") end,
  remove = function(l, v) table.remove(l, l:index(v)+1) end,
}
DICT.__index = { update = function(d, o) for k, v in pairs(o) do rawset(d, k, v) end end }
local function EQ(a, b)
  if a == b then return true end
  if getmetatable(a) ~= LIST or getmetatable(b) ~= LIST or #a ~= #b then return false end
  for i = 1, #a do if not EQ(a[i], b[i]) then return false end end
  return true
end
local function TRUE(v)
  if v == nil or v == false or v == 0 or v == "" then return false end
  local m = getmetatable(v)
  if m == LIST then return #v > 0 end
  if m == DICT then return next(v) ~= nil end
  return true
end
local function AND(a, f) if TRUE(a) then return f() end return a end
local function OR(a, f) if TRUE(a) then return a end return f() end
local function IDX(c, k)
  if getmetatable(c) == LIST then
    if k < 0 then k = #c + k end
    local v = c[k+1]
    if v == nil then error("IndexError " .. k) end
    return v
  end
  local v = c[k]
  if v == nil then error("KeyError " .. tostring(k)) end
  return v
end
local function SET(c, k, v) if getmetatable(c) == LIST then c[k+1] = v else c[k] = v end end
local function DEL(c, k) if getmetatable(c) == LIST then table.remove(c, k+1) else c[k] = nil end end
local function HAS(c, v)
  if getmetatable(c) == LIST then
    for i = 1, #c do if EQ(c[i], v) then return true end end
    return false
  end
  return c[v] ~= nil
end
local function ADD(a, b)
  if type(a) == "number" then return a + b end
  if type(a) == "string" then return a .. b end
  local r = {}
  for i = 1, #a do r[i] = a[i] end
  for i = 1, #b do r[#r+1] = b[i] end
  return L(r)
end
local function ITER(c)
  local i = 0
  if type(c) == "string" then
    return function() i = i + 1 if i <= #c then return c:sub(i, i) end end
  end
  if getmetatable(c) == DICT then
    local k return function() k = next(c, k) return k end
  end
  return function() i = i + 1 return c[i] end
end
local function LEN(c) return #c end
local function STR(v)
  if v == true then return "True" elseif v == false then return "False" elseif v == nil then return "None" end
  if type(v) == "number" and v == floor(v) then return string.format("%d", v) end
  return tostring(v)
end
local function ROUND(x)
  local f = floor(x)
  if x - f > 0.5 or (x - f == 0.5 and f % 2 == 1) then return f + 1 end
  return f
end
local function ENUM(c)
  local r, i = L{}, 0
  for v in ITER(c) do r[i+1] = L{i, v} i = i + 1 end
  return r
end
local function DICT_(pairsList) local d = D{} for p in ITER(pairsList) do d[p[1]] = p[2] end return d end
local function ANY(l) for v in ITER(l) do if TRUE(v) then return true end end return false end
local function CLASS()
  local c = {}
  c.__index = c
  return setmetatable(c, {__call = function(cls, ...)
    local o = setmetatable({}, cls)
    if cls.__init__ then cls.__init__(o, ...) end
    return o
  end})
end
local function NOOP() end
local function randint(a, b) return math.random(a, b) end
local function randrange(a, b) if not b then a, b = 0, a end return math.random(a, b-1) end
local function choice(l) return l[math.random(1, #l)] end

-- ===== экран 72x40 =====
local SW, SH = 72, 40
local P2 = {[0]=1,2,4,8,16,32,64,128}
local screen = {}
for i = 0, SW*SH-1 do screen[i] = 0 end
local function pset(x, y, c)
  x, y = floor(x), floor(y)
  if x >= 0 and x < SW and y >= 0 and y < SH then screen[y*SW+x] = c end
end
local function draw(data, x, y, w, h, key, mx, my, offset, mask)
  x, y = floor(x), floor(y)
  offset, mx, my = offset or 0, TRUE(mx), TRUE(my)
  for j = 0, h-1 do
    local sy = my and h-1-j or j
    for i = 0, w-1 do
      local sx = mx and w-1-i or i
      local n = offset + floor(sy/8)*w + sx + 1
      local bit = floor((data[n] or 0) / P2[sy%8]) % 2
      local show = bit ~= key
      if mask then show = floor((mask[n] or 0) / P2[sy%8]) % 2 == 1 end
      if show then pset(x+i, y+j, bit) end
    end
  end
end

-- стандартный шрифт 5x7 (только нужные игре символы), по строкам
local FONT = {
  N={17,25,21,19,17,17,17}, G={14,17,16,23,17,17,14}, L={16,16,16,16,16,16,31},
  A={14,17,17,31,17,17,17}, M={17,27,21,21,17,17,17}, E={31,16,16,30,16,16,31},
  O={14,17,17,17,17,17,14}, V={17,17,17,17,17,10,4}, R={30,17,17,30,20,18,17},
  a={0,0,14,1,15,17,15}, d={1,1,15,17,17,17,15}, e={0,0,14,17,31,16,14},
  m={0,0,26,21,21,21,21}, o={0,0,14,17,17,17,14}, w={0,0,17,17,21,21,10},
}

-- ===== ввод =====
local held, latch = {}, {}
local function button(...)
  local names, b = {...}, {}
  function b:pressed()
    for _, n in ipairs(names) do
      local k = keys[n]
      if k and (held[k] or latch[k]) then return true end
    end
    return false
  end
  function b:justPressed()
    local r = false
    for _, n in ipairs(names) do
      local k = keys[n]
      if k and latch[k] then latch[k] = nil r = true end
    end
    return r
  end
  return b
end

-- ===== вывод =====
local out = term.current()
local function present()
  local tw, th = out.getSize()
  local k = math.max(1, math.min(floor(tw*2/SW), floor(th*3/SH)))
  local cw, ch = math.ceil(SW*k/2), math.ceil(SH*k/3)
  local ox, oy = floor((tw-cw)/2), floor((th-ch)/2)
  local function px(x, y)
    x, y = floor(x/k), floor(y/k)
    if x >= SW or y >= SH then return 0 end
    return screen[y*SW+x]
  end
  for cy = 0, ch-1 do
    local chars, fg, bg = {}, {}, {}
    for cx = 0, cw-1 do
      local x, y = cx*2, cy*3
      local last = px(x+1, y+2)
      local b = {px(x,y), px(x+1,y), px(x,y+1), px(x+1,y+1), px(x,y+2)}
      local code = 128
      for i = 1, 5 do if b[i] ~= last then code = code + P2[i-1] end end
      chars[cx+1] = string.char(code)
      fg[cx+1] = last == 1 and "f" or "0"
      bg[cx+1] = last == 1 and "0" or "f"
    end
    out.setCursorPos(ox+1, oy+cy+1)
    out.blit(table.concat(chars), table.concat(fg), table.concat(bg))
  end
end

local function wait(seconds)
  local timer = os.startTimer(seconds)
  while true do
    local ev, a = os.pullEventRaw()
    if ev == "terminate" or (ev == "key" and a == keys.q) then error("QUIT", 0)
    elseif ev == "key" then
      if not held[a] then latch[a] = true end
      held[a] = true
    elseif ev == "key_up" then held[a] = nil
    elseif ev == "term_resize" or ev == "monitor_resize" then out.clear()
    elseif ev == "timer" and a == timer then return end
  end
end

-- ===== замена библиотеки thumby =====
local display = {}
function display:setFPS() end
function display:fill(c) for i = 0, SW*SH-1 do screen[i] = c end end
function display:setPixel(x, y, c) pset(x, y, c) end
function display:blit(data, x, y, w, h, key, mx, my) draw(data, x, y, w, h, key or -1, mx, my) end
function display:blitWithMask(data, x, y, w, h, key, mx, my, mask) draw(data, x, y, w, h, key, mx, my, 0, mask) end
function display:drawSprite(s)
  local size = s.width * math.ceil(s.height/8)
  draw(s.bitmap, s.x, s.y, s.width, s.height, s.key, s.mirrorX, s.mirrorY, s.currentFrame*size)
end
function display:drawFilledRectangle(x, y, w, h, c)
  for i = 0, w-1 do for j = 0, h-1 do pset(x+i, y+j, c) end end
end
function display:drawLine(x0, y0, x1, y1, c)
  local n = math.max(math.abs(x1-x0), math.abs(y1-y0))
  for i = 0, n do pset(x0+(x1-x0)*i/math.max(n,1)+0.5, y0+(y1-y0)*i/math.max(n,1)+0.5, c) end
end
function display:drawText(s, x, y, c)
  for n = 1, #s do
    local g = FONT[s:sub(n, n)]
    if g then
      for row = 1, 7 do
        for col = 0, 4 do
          if floor(g[row] / P2[4-col]) % 2 == 1 then pset(x+(n-1)*6+col, y+row-1, c) end
        end
      end
    end
  end
end
function display:update()
  present()
  wait(0.05)
  -- короткое нажатие действует не дольше одного кадра для pressed()
  for k in pairs(latch) do
    if latch[k] == 2 then latch[k] = nil else latch[k] = 2 end
  end
end

local speaker
local audio = {}
function audio:play(freq)
  if not speaker then return end
  local p = floor(12*math.log(freq/185)/math.log(2) + 0.5)
  while p > 24 do p = p - 12 end
  while p < 0 do p = p + 12 end
  pcall(speaker.playNote, "bit", 1, p)
end
function audio:playBlocking(freq, ms) self:play(freq) wait((ms or 50)/1000) end
function audio:stop() end

local Sprite = CLASS()
function Sprite:__init__(w, h, data, x, y, key, mx, my)
  self.width, self.height, self.bitmap = w, h, data
  self.x, self.y = x or 0, y or 0
  self.key, self.mirrorX, self.mirrorY = key or -1, mx or 0, my or 0
  self.currentFrame = 0
  self.frameCount = math.max(1, floor(#data / (w*math.ceil(h/8))))
end
function Sprite:setFrame(n) self.currentFrame = floor(n) % self.frameCount end

local thumby = {display=display, audio=audio, Sprite=Sprite,
  buttonA=button("space", "z"), buttonB=button("x", "leftShift"),
  buttonU=button("up", "w"), buttonD=button("down", "s"),
  buttonL=button("left", "a"), buttonR=button("right", "d")}
local function any(list, method)
  local r = false
  for _, b in ipairs(list) do if thumby[b][method](thumby[b]) then r = true end end
  return r
end
local DPAD, ACT = {"buttonU","buttonD","buttonL","buttonR"}, {"buttonA","buttonB"}
function thumby.dpadPressed() return any(DPAD, "pressed") end
function thumby.dpadJustPressed() return any(DPAD, "justPressed") end
function thumby.actionPressed() return any(ACT, "pressed") end
thumby.thumbyHardware = {reset = function() error("RESET", 0) end}

local function sleep(s) wait(s) end

-- ===== файлы и json =====
local function encode(v)
  if getmetatable(v) == LIST then
    local r = {}
    for i = 1, #v do r[i] = encode(v[i]) end
    return "[" .. table.concat(r, ",") .. "]"
  end
  if type(v) == "string" then return '"' .. v:gsub('[\\"]', "\\%0") .. '"' end
  return tostring(v)
end
local function decode(s)
  local pos = 1
  local function value()
    pos = s:find("[^%s,]", pos)
    local c = s:sub(pos, pos)
    if c == "[" then
      pos = pos + 1
      local r = L{}
      while true do
        pos = s:find("[^%s,]", pos)
        if s:sub(pos, pos) == "]" then pos = pos + 1 return r end
        r[#r+1] = value()
      end
    elseif c == '"' then
      local e = s:find('"', pos+1, true)
      local r = s:sub(pos+1, e-1)
      pos = e + 1
      return r
    end
    local word = s:match("^[%w%.%-%+]+", pos)
    pos = pos + #word
    if word == "true" then return true elseif word == "false" then return false end
    return assert(tonumber(word))
  end
  return value()
end
local SAVE = fs.combine(shell and fs.getDir(shell.getRunningProgram()) or "", "thelda_save.json")
local function OPEN(_, mode) return {mode = mode or "r"} end
local json = {}
function json:load()
  local h = assert(fs.open(SAVE, "r"))
  local s = h.readAll()
  h.close()
  return decode(s)
end
function json:dump(value)
  local h = fs.open(SAVE, "w")
  if h then h.write(encode(value)) h.close() end
end

-- ===== модули =====
local MODULES, loaded = {}, {}
local function IMPORT(name)
  if name == "thumby" then return thumby end
  if name == "json" then return json end
  if name == "gc" then return {collect = NOOP} end
  if name == "sys" then return {path = L{}} end
  if name == "random" then return {choice=choice, randrange=randrange, randint=randint} end
  if name == "time" then return {sleep=sleep} end
  if not loaded[name] then loaded[name] = MODULES[name]() end
  return loaded[name]
end
local function GETATTR(m, k) return m[k] end

MODULES["Thelda"] = function()
 local gc, thumby, json, path, fonthandler, Player, EnemyController, SceneController, HudController, font_handler, scene_controller, enemy_controller, loadgame, title_screen, menu, menu2, playing, start_button_pressed, arrow_position_y, arrow, savedata, my_player, hud_controller
 gc = IMPORT("gc")
 thumby = IMPORT("thumby")
 gc:collect()
 json = IMPORT("json")
 gc:collect()
 path = IMPORT("sys").path
 path:append("/Games/Thelda")
 fonthandler = IMPORT("fonthandler")
 gc:collect()
 Player = IMPORT("player").Player
 gc:collect()
 EnemyController = IMPORT("enemycontroller").EnemyController
 gc:collect()
 SceneController = IMPORT("scenecontroller").SceneController
 gc:collect()
 HudController = IMPORT("hudcontroller").HudController
 gc:collect()
 thumby.display:setFPS(20)
 font_handler = fonthandler.FontHandler()
 gc:collect()
 scene_controller = SceneController()
 gc:collect()
 enemy_controller = EnemyController()
 loadgame = function()
  local savefile, thisdata
  do
   local savefile = OPEN("/Games/Thelda/save.json","r")
   thisdata = json:load(savefile)
   do return thisdata end
  end
 end
 gc:collect()
 title_screen = BA(L{0,252,14,246,26,234,234,234,106,106,106,234,106,234,106,234,106,234,234,234,234,106,234,234,234,106,234,234,234,106,106,234,234,106,234,234,234,106,106,234,234,106,106,234,234,234,106,106,106,234,106,106,106,234,234,234,234,234,234,234,234,234,234,234,234,234,234,26,22,14,252,0,0,255,0,255,0,255,255,255,159,164,183,55,244,246,52,55,52,4,5,207,247,52,5,197,63,196,244,53,7,196,13,244,247,20,20,21,7,204,7,244,7,12,253,254,7,247,244,53,52,103,204,30,63,255,7,247,23,23,55,199,15,63,255,255,255,255,255,0,0,0,255,0,0,255,0,255,0,255,255,255,207,147,156,159,135,224,248,199,153,158,159,135,227,243,194,146,158,143,129,224,198,152,159,159,145,145,145,128,230,192,158,159,152,152,155,155,131,128,199,158,152,153,152,159,192,224,192,159,156,132,229,228,223,152,128,135,255,255,255,0,0,0,255,0,0,255,254,253,251,250,120,184,216,184,120,248,248,248,248,248,248,248,248,248,248,56,184,56,248,56,184,120,248,56,184,184,248,56,184,184,248,56,184,184,248,248,248,248,248,56,248,120,184,120,248,56,248,248,248,248,248,248,248,248,248,120,184,216,184,120,248,248,252,254,255,0,0,63,127,119,115,116,118,116,114,116,118,116,115,119,127,127,127,127,127,127,127,120,126,126,127,120,126,121,127,120,122,123,127,122,122,120,127,122,122,120,127,127,127,127,127,127,127,120,126,120,127,127,127,127,127,127,127,127,119,115,116,118,116,114,116,118,116,115,119,127,63,0})
 gc:collect()
 menu = true
 menu2 = false
 while TRUE(menu) do
  thumby.display:fill(0)
  thumby.display:blit(title_screen,0,0,72,40,(-1),0,0)
  playing = false
  start_button_pressed = thumby.buttonA:justPressed()
  if TRUE(start_button_pressed) then
   menu2 = true
   menu = false
   arrow_position_y = 19
   gc:collect()
  else
   menu = true
  end
  thumby.display:update()
 end
 while TRUE(menu2) do
  thumby.display:fill(1)
  thumby.display:drawText("New Game",10,17,0)
  thumby.display:drawText("Load Game",10,25,0)
  arrow = BA(L{0,0,5})
  thumby.display:blit(arrow,6,arrow_position_y,3,3,(-1),0,0)
  if (arrow_position_y == 19) then
   if TRUE(thumby:dpadJustPressed()) then
    arrow_position_y = 27
    thumby.display:blit(arrow,6,arrow_position_y,3,3,(-1),0,0)
   end
  elseif (arrow_position_y == 27) then
   if TRUE(thumby:dpadJustPressed()) then
    arrow_position_y = 19
    thumby.display:blit(arrow,6,arrow_position_y,3,3,(-1),0,0)
   end
  end
  if TRUE(thumby.buttonA:justPressed()) then
   if (arrow_position_y == 19) then
    savedata = L{6,6,0,0,0,true,L{},L{}}
    menu2 = false
    playing = true
   else
    if pcall(function()
     savedata = loadgame()
    end) then
     scene_controller.isDangerous = IDX(savedata,5)
     scene_controller.doors_unlocked = IDX(savedata,6)
     scene_controller.keys_used = IDX(savedata,7)
     gc:collect()
    else
     savedata = L{6,6,0,0,0,true,L{},L{}}
    end
    menu2 = false
    playing = true
   end
   NOOP(savedata)
  end
  thumby.display:update()
 end
 my_player = Player(enemy_controller,scene_controller,thumby,savedata)
 gc:collect()
 hud_controller = HudController(my_player)
 gc:collect()
 while TRUE(playing) do
  thumby.display:fill(1)
  scene_controller:build_scene(scene_controller.scene_x,scene_controller.scene_y,font_handler,thumby.display,enemy_controller)
  enemy_controller:populate_enemies(scene_controller)
  enemy_controller:move_enemies(scene_controller,my_player)
  enemy_controller:attack(my_player)
  enemy_controller:display_loot(my_player,enemy_controller,thumby.display)
  if not TRUE(my_player.swinging) then
   my_player:move_player(scene_controller,enemy_controller,thumby,json)
   my_player:use_item(enemy_controller,thumby)
  end
  if not TRUE(scene_controller.isDangerous) then
   my_player:swing_sword(enemy_controller,thumby)
  end
  hud_controller:display_hearts(my_player)
  hud_controller:display_rupees(font_handler,my_player)
  hud_controller:display_keys(font_handler,my_player)
  hud_controller:display_bombs(font_handler,my_player)
  hud_controller:pause_game(font_handler,my_player)
  my_player:hit_detection(enemy_controller,thumby)
  my_player:death(thumby.display)
  thumby.display:update()
 end
 return {gc=gc, thumby=thumby, json=json, path=path, fonthandler=fonthandler, Player=Player, EnemyController=EnemyController, SceneController=SceneController, HudController=HudController, font_handler=font_handler, scene_controller=scene_controller, enemy_controller=enemy_controller, loadgame=loadgame, title_screen=title_screen, menu=menu, menu2=menu2, playing=playing, start_button_pressed=start_button_pressed, arrow_position_y=arrow_position_y, arrow=arrow, savedata=savedata, my_player=my_player, hud_controller=hud_controller}
end
MODULES["bosses"] = function()
 local Sprite, display, gc, path, choice, randrange, randint, Aquamentus
 Sprite = IMPORT("thumby").Sprite
 display = IMPORT("thumby").display
 gc = IMPORT("gc")
 path = IMPORT("sys").path
 path:append("/Games/Thelda")
 choice = IMPORT("random").choice
 randrange = IMPORT("random").randrange
 randint = IMPORT("random").randint
 Aquamentus = CLASS()
 Aquamentus.__init__ = function(self,x,y,identity)
  self.identity = identity
  self.enemy_type = "aquamentus"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 6
  self.health = 6
  self.frozen = false
  self.is_dead = false
  self.attack_speed = 199
  self.magic = L{}
  self.prespawn = false
  self.walk_distance = 0
  self.direction = (-1)
  self.blank_map = BA(L{255,255,255,255,255,255,255,255,255,255,3,3,3,3,3,3,3,3,3,3})
  self.prespawn_map = BA(L{25,233,242,252,224,222,95,219,231,15,3,0,1,2,2,2,2,0,1,2})
  self.prespawn_mask = BA(L{230,246,255,255,255,225,224,228,248,240,0,1,3,1,1,1,1,3,3,1})
  self.has_fired = false
  self:pick_new_direction_and_distance()
  self.move_tick = 0
  self.spawn_animation_counter = 0
 end
 Aquamentus.pick_new_direction_and_distance = function(self)
  self.direction = choice(L{(-1),1})
  self.walk_distance = randint(1,6)
  self.target_x = ADD(self.x,(self.direction * self.walk_distance))
  if EQ(self.direction,(-1)) then
   self.target_x = math.max(35,self.target_x)
  else
   self.target_x = math.min(55,self.target_x)
  end
 end
 Aquamentus.move = function(self)
  if (self.move_tick == 0) then
   if EQ(self.direction,(-1)) then
    self.x = math.max(35,(self.x - 1))
   else
    self.x = math.min(55,(self.x + 1))
   end
   if (EQ(self.x,self.target_x) or (EQ(self.direction,(-1)) and (self.x == 35)) or ((self.direction == 1) and (self.x == 55))) then
    self:pick_new_direction_and_distance()
   end
  end
  self.move_tick = ((self.move_tick + 1) % 4)
 end
 return {Sprite=Sprite, display=display, gc=gc, path=path, choice=choice, randrange=randrange, randint=randint, Aquamentus=Aquamentus}
end
MODULES["dungeons1"] = function()
 local randint, Sprite, Heart_Container, NSDoorway, EWDoorway, NSLock, EWLock, Scenes80
 randint = IMPORT("random").randint
 Sprite = IMPORT("thumby").Sprite
 Heart_Container = IMPORT("items").Heart_Container
 NSDoorway = CLASS()
 NSDoorway.__init__ = function(self,x,y)
  self.doorway = BA(L{31,31,31,31,31,31})
  self.x = x
  self.y = y
  self.size_x = 6
 end
 EWDoorway = CLASS()
 EWDoorway.__init__ = function(self,x,y)
  self.doorway = BA(L{31,31,31,31,31})
  self.x = x
  self.y = y
  self.size_x = 5
 end
 NSLock = CLASS()
 NSLock.__init__ = function(self,x,y,identity)
  self.lock = BA(L{0,14,10,10,14,0})
  self.identity = identity
  self.x = x
  self.y = y
  self.size_x = 6
 end
 EWLock = CLASS()
 EWLock.__init__ = function(self,x,y,identity)
  self.lock = BA(L{0,14,10,14,0})
  self.identity = identity
  self.x = x
  self.y = y
  self.size_x = 5
 end
 Scenes80 = CLASS()
 Scenes80.__init__ = function(self)
  self.scenes = D{["scene -797,404"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35}},["doorways"]=L{EWDoorway(1,20)},["blocks"]=L{L{11,10},L{16,10},L{21,10},L{26,10},L{31,10},L{36,10},L{41,10},L{46,10},L{51,10},L{56,10},L{11,15},L{56,15},L{11,20},L{56,20},L{11,25},L{16,25},L{21,25},L{26,25},L{41,25},L{46,25},L{51,25},L{56,25}},["bushes"]=L{L{26,15},L{41,15},L{21,20},L{46,20}}},["scene -798,403"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{EWDoorway(1,20),NSDoorway(33,5)},["blocks"]=L{L{11,15},L{21,15},L{31,15},L{36,15},L{46,15},L{56,15},L{11,25},L{21,25},L{31,25},L{36,25},L{46,25},L{56,25}}},["scene -798,404"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{EWDoorway(66,20),NSDoorway(33,35)},["blocks"]=L{L{46,10},L{51,10},L{56,10},L{61,10},L{56,15},L{61,15},L{56,25},L{61,25},L{46,30},L{51,30},L{56,30},L{61,30}},["items"]=L{Heart_Container(55,20,"HC01")},["enemies"]=D{["aquamentus"]=L{L{45,15,"D1E39"}}}},["scene -799,400"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35},L{66,20}},["doorways"]=L{EWDoorway(1,20)},["blocks"]=L{L{16,15},L{21,15},L{46,15},L{51,15},L{16,20},L{21,20},L{46,20},L{51,20},L{16,25},L{21,25},L{46,25},L{51,25}},["enemies"]=D{["stalfos"]=L{"D1E01","D1E02","D1E03","D1E04"}},["keys"]=L{L{0,0,false,"K101",false}}},["scene -799,402"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35},L{66,20}},["doorways"]=L{EWDoorway(1,20)},["blocks"]=L{L{16,15},L{51,15},L{16,25},L{51,25}},["enemies"]=D{["keese"]=L{L{randint(11,56),randint(10,25),"D1E16"},L{randint(11,56),randint(10,25),"D1E17"},L{randint(11,56),randint(10,25),"D1E18"},L{randint(11,56),randint(10,25),"D1E19"},L{randint(11,56),randint(10,25),"D1E20"}}}},["scene -799,403"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{EWDoorway(1,20),EWDoorway(66,20)},["blocks"]=L{L{21,15},L{21,25},L{46,15},L{46,25}}},["scene -800,400"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{NSDoorway(33,5),NSDoorway(33,35),EWDoorway(66,20),EWDoorway(1,20)},["locks"]=L{NSLock(33,5,"D101")},["blocks"]=L{L{11,15},L{26,15},L{41,15},L{56,15},L{11,25},L{26,25},L{41,25},L{56,25}}},["scene -800,401"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{1,20},L{66,20}},["doorways"]=L{NSDoorway(33,5),NSDoorway(33,35)},["blocks"]=L{L{31,15},L{36,15},L{31,20},L{36,20},L{31,25},L{36,25}},["enemies"]=D{["stalfos"]=L{"D1E05","D1E06","D1E07"}}},["scene -800,402"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{EWDoorway(1,20),EWDoorway(66,20),NSDoorway(33,35)},["blocks"]=L{L{21,15},L{21,25},L{46,15},L{46,25}},["enemies"]=D{["stalfos"]=L{"D1E08","D1E09","D1E10","D1E11","D1E12"}},["keys"]=L{L{36,15,true,"K103",true}}},["scene -800,403"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{NSDoorway(33,5),EWDoorway(66,20),EWDoorway(1,20)},["blocks"]=L{L{16,15},L{21,15},L{46,15},L{51,15},L{31,20},L{36,20},L{16,25},L{21,25},L{46,25},L{51,25}}},["scene -800,404"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{1,20},L{66,20}},["doorways"]=L{NSDoorway(33,5),NSDoorway(33,35)},["bushes"]=L{L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{6,15},L{26,15},L{31,15},L{51,15},L{6,20},L{16,20},L{26,20},L{41,20},L{51,20},L{61,20},L{16,25},L{36,25},L{41,25},L{61,25},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{41,30},L{46,30},L{51,30},L{56,30},L{61,30}},["enemies"]=D{["stalfos"]=L{"D1E26","D1E27","D1E28"}}},["scene -800,405"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{66,20}},["doorways"]=L{NSDoorway(33,35),EWDoorway(1,20)},["bushes"]=L{L{11,15},L{16,15},L{51,15},L{56,15},L{11,20},L{26,20},L{31,20},L{36,20},L{41,20},L{56,20},L{11,25},L{16,25},L{51,25},L{56,25}},["enemies"]=D{["stalfos"]=L{"D1E29","D1E30","D1E31"}}},["scene -801,402"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{1,20}},["doorways"]=L{NSDoorway(33,5),EWDoorway(66,20)},["blocks"]=L{L{31,15},L{36,15},L{31,20},L{36,20},L{31,25},L{36,25}},["locks"]=L{NSLock(33,5,"D102")},["enemies"]=D{["keese"]=L{L{randint(11,56),randint(10,25),"D1E21"},L{randint(11,56),randint(10,25),"D1E22"},L{randint(11,56),randint(10,25),"D1E23"},L{randint(11,56),randint(10,25),"D1E24"},L{randint(11,56),randint(10,25),"D1E25"}}}},["scene -801,403"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doorways"]=L{EWDoorway(1,20),EWDoorway(66,20),NSDoorway(33,35)},["pushableblocks"]=L{L{31,20,"left","D1PB01"}},["blocklocks"]=L{L{1,20,"D1PB01","EW"}},["enemies"]=D{["gel"]=L{"D1E32","D1E33","D1E34"}}},["scene -801,405"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35},L{1,20}},["doorways"]=L{EWDoorway(66,20)},["blocks"]=L{L{36,15},L{41,20},L{36,25}},["doors"]=L{L{36,20}},["stairs"]=L{L{36,20}},["pushableblocks"]=L{L{31,20,"down","D1PB02"}},["enemies"]=D{["blade"]=L{L{6,10,25,7,"D1E35"},L{60,10,25,7,"D1E36"},L{6,30,25,7,"D1E37"},L{60,30,25,7,"D1E38"}}}},["scene -801,400"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35},L{1,20}},["doorways"]=L{EWDoorway(66,20)},["keys"]=L{L{51,30,true,"K102",true}},["enemies"]=D{["keese"]=L{L{10,13,"D1E13"},L{18,18,"D1E14"},L{10,28,"D1E15"}}}},["scene -802,403"]=D{["barriers"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35},L{33,5},L{33,35},L{1,20}},["doorways"]=L{EWDoorway(66,20)}}}
 end
 return {randint=randint, Sprite=Sprite, Heart_Container=Heart_Container, NSDoorway=NSDoorway, EWDoorway=EWDoorway, NSLock=NSLock, EWLock=EWLock, Scenes80=Scenes80}
end
MODULES["enemycontroller"] = function()
 local Sprite, display, gc, path, choice, randrange, randint, Octorok, Tektite, Zora, Leever, Stalfos, Keese, Gel, Blade, Rock, Magic, EnemyController
 Sprite = IMPORT("thumby").Sprite
 display = IMPORT("thumby").display
 gc = IMPORT("gc")
 path = IMPORT("sys").path
 path:append("/Games/Thelda")
 choice = IMPORT("random").choice
 randrange = IMPORT("random").randrange
 randint = IMPORT("random").randint
 Octorok = CLASS()
 Octorok.__init__ = function(self,x,y,facingDirection,walk_distance,rocks,identity)
  self.identity = identity
  self.enemy_type = "octorok"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 1
  self.health = 1
  self.frozen = false
  self.freeze_counter = 0
  self.is_dead = false
  self.attack_speed = 199
  self.prespawn = true
  self.blank_map = BA(L{31,31,31,31,31})
  self.prespawn_map = BA(L{25,5,14,20,19})
  self.enemy_up_map = BA(L{7,10,0,10,7})
  self.enemy_up_map_2 = BA(L{19,9,1,9,19})
  self.enemy_right_map = BA(L{0,10,17,27,17})
  self.enemy_right_map_2 = BA(L{17,10,0,17,31})
  self.directions = L{"up","down","left","right"}
  self.facingDirection = facingDirection
  self.colliding_wall = nil
  self.move_speed = 1
  self.move_buffer = 0
  self.walk_distance = walk_distance
  self.distance_count = 0
  self.attack_counter = 0
  self.rocks = rocks
 end
 Tektite = CLASS()
 Tektite.__init__ = function(self,x,y,identity)
  self.identity = identity
  self.enemy_type = "tektite"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 1
  self.health = 1
  self.frozen = false
  self.freeze_counter = 0
  self.is_dead = false
  self.attack_speed = 199
  self.prespawn = true
  self.move_speed = 1
  self.animation_counter = 0
  self.is_jumping = false
  self.apex_reached = false
  self.jump_counter = 0
  self.jump_direction = ""
  self.jump_x = int
  self.jump_y = int
  self.prejump_x = int
  self.prejump_y = int
  self.blank_map = BA(L{31,31,31,31,31})
  self.prespawn_map = BA(L{25,5,14,20,19})
  self.extended_map = BA(L{5,26,24,26,5})
  self.crouched_map = BA(L{3,21,17,21,3})
 end
 Zora = CLASS()
 Zora.__init__ = function(self,x,y,identity)
  self.identity = identity
  self.enemy_type = "zora"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 3
  self.health = 3
  self.frozen = false
  self.freeze_counter = 0
  self.is_dead = false
  self.attack_speed = 199
  self.magic = L{}
  self.prespawn = true
  self.spawn_animation_counter = 0
  self.blank_map = BA(L{31,31,31,31,31})
  self.prespawn_map = BA(L{25,5,14,20,19})
  self.surface_map_1 = BA(L{15,15,23,23,23})
  self.surface_map_2 = BA(L{23,23,15,15,15})
  self.surface_map_3 = BA(L{23,15,15,23,23})
  self.attack_map = BA(L{1,10,8,10,1})
  self.has_fired = false
 end
 Leever = CLASS()
 Leever.__init__ = function(self,x,y,identity)
  self.identity = identity
  self.enemy_type = "leever"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 3
  self.health = 3
  self.frozen = false
  self.freeze_counter = 0
  self.is_dead = false
  self.prespawn = true
  self.spawn_animation_counter = 0
  self.is_buried = true
  self.directions = L{"up","down","left","right"}
  self.facingDirection = ""
  self.colliding_wall = nil
  self.move_speed = 1
  self.move_buffer = 0
  self.walk_distance = 5
  self.distance_count = 0
  self.blank_map = BA(L{31,31,31,31,31})
  self.prespawn_map = BA(L{31,31,31,31,31})
  self.surface_map_1 = BA(L{15,31,15,31,15})
  self.surface_map_2 = BA(L{15,23,15,23,15})
  self.surface_map_3 = BA(L{15,19,3,19,15})
  self.attacking_map_1 = BA(L{15,4,1,4,15})
  self.attacking_map_2 = BA(L{14,5,0,5,14})
 end
 Stalfos = CLASS()
 Stalfos.__init__ = function(self,x,y,facingDirection,walk_distance,identity)
  self.identity = identity
  self.enemy_type = "stalfos"
  self.x = x
  self.y = y
  self.damage = 1
  self.health = 2
  self.frozen = false
  self.freeze_counter = 0
  self.starting_health = 2
  self.animation_counter = 0
  self.map = BA(L{27,21,16,5,28})
  self.directions = L{"up","down","left","right"}
  self.prespawn = true
  self.prespawn_map = BA(L{25,5,14,20,19})
  self.facingDirection = facingDirection
  self.walk_distance = walk_distance
  self.distance_count = 0
  self.move_buffer = 0
  self.is_dead = false
  self.move_speed = 1
  self.has_key = false
  self.blank_map = BA(L{31,31,31,31,31})
 end
 Keese = CLASS()
 Keese.__init__ = function(self,x,y,identity)
  self.identity = identity
  self.enemy_type = "keese"
  self.x = x
  self.y = y
  self.damage = 1
  self.starting_health = 1
  self.health = 1
  self.frozen = false
  self.freeze_counter = 0
  self.is_dead = false
  self.attack_speed = randrange(20,60)
  self.prespawn = true
  self.animation_counter = 0
  self.is_flying = false
  self.fly_counter = 0
  self.flight_time = 120
  self.blank_map = BA(L{31,31,31,31,31})
  self.prespawn_map = BA(L{31,19,25,19,31})
  self.flap1_map = BA(L{25,29,27,29,25})
  self.flap2_map = BA(L{23,19,27,19,23})
 end
 Gel = CLASS()
 Gel.__init__ = function(self,x,y,facingDirection,walk_distance,identity)
  self.identity = identity
  self.enemy_type = "gel"
  self.x = x
  self.y = y
  self.damage = 1
  self.health = 1
  self.frozen = false
  self.freeze_counter = 0
  self.starting_health = 1
  self.animation_counter = 0
  self.map = BA(L{31,19,21,19,31})
  self.move_map = BA(L{31,23,19,23,31})
  self.directions = L{"up","down","left","right"}
  self.prespawn = true
  self.prespawn_map = BA(L{25,5,14,20,19})
  self.facingDirection = facingDirection
  self.walk_distance = walk_distance
  self.distance_count = 0
  self.move_buffer = 0
  self.is_dead = false
  self.move_speed = 5
  self.has_key = false
  self.blank_map = BA(L{31,31,31,31,31})
 end
 Blade = CLASS()
 Blade.__init__ = function(self,x,y,h_move_distance,v_move_distance,identity)
  self.identity = identity
  self.enemy_type = "blade"
  self.x = x
  self.y = y
  self.starting_x = x
  self.starting_y = y
  self.damage = 1
  self.map = BA(L{21,0,17,0,21})
  self.directions = L{"up","down","left","right"}
  self.horizontal_move_distance = h_move_distance
  self.vertical_move_distance = v_move_distance
  self.distance_count = 0
  self.move_buffer = 0
  self.move_speed = 1
  self.prespawn = false
  self.frozen = false
  self.attacking = false
  self.attacking_direction = "Null"
 end
 Rock = CLASS()
 Rock.__init__ = function(self,enemy)
  self.parent_enemy = enemy
  self.x = (enemy.x + 1)
  self.y = (enemy.y + 1)
  self.rock = BA(L{0,2,0})
  self.direction = enemy.facingDirection
  self.speed = 2
  self.timer = 0
  self.lifespan = 10
  self.reflected = false
 end
 Rock.move = function(self)
  if (self.direction == "up") then
   self.y = (self.y - self.speed)
   if TRUE(self.reflected) then
    self.x = (self.x - self.speed)
   end
  elseif (self.direction == "down") then
   self.y = ADD(self.y,self.speed)
   if TRUE(self.reflected) then
    self.x = ADD(self.x,self.speed)
   end
  elseif (self.direction == "right") then
   self.x = ADD(self.x,self.speed)
   if TRUE(self.reflected) then
    self.y = ADD(self.y,self.speed)
   end
  elseif (self.direction == "left") then
   self.x = (self.x - self.speed)
   if TRUE(self.reflected) then
    self.y = (self.y - self.speed)
   end
  end
  self.timer = (self.timer + 1)
  self.rock_sprite = Sprite(3,3,self.rock,self.x,self.y,(-1),nil,nil)
 end
 Magic = CLASS()
 Magic.__init__ = function(self,enemy,player_x,player_y)
  self.enemy = enemy
  self.target_x = (player_x + 6)
  self.target_y = (player_y + 6)
  self.x = (enemy.x + 1)
  self.y = (enemy.y + 1)
  self.dir = L{(self.target_x - self.x),(self.target_y - self.y)}
  self.length = ADD(math.abs(IDX(self.dir,0)),math.abs(IDX(self.dir,1)))
  self.magic_map = BA(L{0,2,0})
  self.magic_map_flash = BA(L{0,0,0})
  self.animation_counter = 0
  self.speed = 2
  self.reflected = false
  self.dir = L{(IDX(self.dir,0) / self.length),(IDX(self.dir,1) / self.length)}
 end
 Magic.move = function(self)
  self.x = ADD(self.x,(IDX(self.dir,0) * self.speed))
  self.y = ADD(self.y,(IDX(self.dir,1) * self.speed))
  if (self.animation_counter == 0) then
   self.magic_sprite = Sprite(3,3,self.magic_map,self.x,self.y,1,nil,nil)
   self.animation_counter = (self.animation_counter + 1)
  elseif (self.animation_counter == 1) then
   self.magic_sprite = Sprite(3,3,self.magic_map_flash,self.x,self.y,1,nil,nil)
   self.animation_counter = (self.animation_counter - 1)
  end
 end
 EnemyController = CLASS()
 EnemyController.__init__ = function(self)
  self.enemies = L{}
  self.loot = L{}
  self.spawn_counter = 0
  self.spawn_time = 30
  self.enemies_killed = false
  self.animation_counter = 0
  self.animation_length = 8
  self.map_to_display = L{}
  self.enemies_used = L{}
 end
 EnemyController.display_death_sprite = function(self,enemy)
  local death_map_1, death_map_2, death_map_3, death_map_4, death_sprite
  death_map_1 = BA(L{255,255,255,239,215,239,255,255,255,1,1,1,1,1,1,1,1,1})
  death_map_2 = BA(L{255,255,239,215,187,215,239,255,255,1,1,1,1,1,1,1,1,1})
  death_map_3 = BA(L{255,239,187,255,125,255,187,239,255,1,1,1,1,1,1,1,1,1})
  death_map_4 = BA(L{238,125,255,255,254,255,255,125,238,0,1,1,1,0,1,1,1,0})
  death_sprite = Sprite(9,9,ADD(ADD(ADD(ADD(ADD(ADD(ADD(death_map_1,death_map_1),death_map_2),death_map_2),death_map_3),death_map_3),death_map_4),death_map_4),(enemy.x - 2),(enemy.y - 2),1,nil,nil)
  death_sprite:setFrame(self.animation_counter)
  display:drawSprite(death_sprite)
  self.animation_counter = (self.animation_counter + 1)
 end
 EnemyController.check_for_overlap = function(self,scene_controller,enemy)
  local elements
  elements = ADD(ADD(ADD(ADD(ADD(ADD(ADD(ADD(scene_controller.walls,scene_controller.bushes),scene_controller.water),scene_controller.trees),scene_controller.barriers),scene_controller.blocks),scene_controller.locks),scene_controller.pushable_blocks),scene_controller.block_locks)
  while TRUE(ANY((function() local r=L{} for x_ in ITER(elements) do local element = x_ r[#r+1]=AND((enemy.x < (element.x + 5)),function() return AND(((enemy.x + 5) > element.x),function() return AND((element.y < (enemy.y + 5)),function() return ((element.y + 5) > enemy.y) end) end) end) end return r end)())) do
   enemy.x = randrange(11,56,5)
   enemy.y = randrange(10,25,5)
  end
  gc:collect()
 end
 EnemyController.populate_enemies = function(self,scene_controller)
  local enemy, octorok, enemyx, enemyy, enemy_facingDirection, enemy_walkDistance, enemy_rocks, tektite, leever, zora, spawn_tile, x, y, stalfos, gel, blade, keese, boss, Aquamentus
  if not TRUE(self.enemies_killed) then
   if EQ(self.enemies,L{}) then
    if (HAS(scene_controller.this_scene,"enemies")) then
     for enemy in ITER(IDX(scene_controller.this_scene,"enemies")) do
      if (enemy == "octorok") then
       for octorok in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        enemyx = randrange(11,56,5)
        enemyy = randrange(10,25,5)
        enemy_facingDirection = choice(L{"up","down","left","right"})
        enemy_walkDistance = randrange(10,30)
        enemy_rocks = L{}
        if not (HAS(self.enemies_used,octorok)) then
         self.enemies:append(Octorok(enemyx,enemyy,enemy_facingDirection,enemy_walkDistance,enemy_rocks,octorok))
         gc:collect()
        end
       end
      end
      if (enemy == "tektite") then
       for tektite in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        enemyx = randrange(11,56,5)
        enemyy = randrange(10,25,5)
        if not (HAS(self.enemies_used,tektite)) then
         self.enemies:append(Tektite(enemyx,enemyy,tektite))
         gc:collect()
        end
       end
      end
      if (enemy == "leever") then
       for leever in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        enemyx = randrange(11,56,5)
        enemyy = randrange(10,25,5)
        if not (HAS(self.enemies_used,leever)) then
         self.enemies:append(Leever(enemyx,enemyy,leever))
         gc:collect()
        end
       end
      end
      if (enemy == "zora") then
       for zora in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        spawn_tile = choice(scene_controller.water)
        x = spawn_tile.x
        y = spawn_tile.y
        if not (HAS(self.enemies_used,zora)) then
         self.enemies:append(Zora(x,y,zora))
         gc:collect()
        end
       end
      end
      if (enemy == "stalfos") then
       for stalfos in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        enemyx = randrange(11,56,5)
        enemyy = randrange(10,25,5)
        enemy_facingDirection = choice(L{"up","down","left","right"})
        enemy_walkDistance = randrange(10,30)
        if not (HAS(self.enemies_used,stalfos)) then
         self.enemies:append(Stalfos(enemyx,enemyy,enemy_facingDirection,enemy_walkDistance,stalfos))
         gc:collect()
        end
       end
      end
      if (enemy == "gel") then
       for gel in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        enemyx = randrange(11,56,5)
        enemyy = randrange(10,25,5)
        enemy_facingDirection = choice(L{"up","down","left","right"})
        enemy_walkDistance = 5
        if not (HAS(self.enemies_used,gel)) then
         self.enemies:append(Gel(enemyx,enemyy,enemy_facingDirection,enemy_walkDistance,gel))
         gc:collect()
        end
       end
      end
      if (enemy == "blade") then
       for blade in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        if not (HAS(self.enemies_used,blade)) then
         self.enemies:append(Blade(IDX(blade,0),IDX(blade,1),IDX(blade,2),IDX(blade,3),IDX(blade,4)))
         gc:collect()
        end
       end
      end
      if (enemy == "keese") then
       for keese in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        if not (HAS(self.enemies_used,IDX(keese,2))) then
         self.enemies:append(Keese(IDX(keese,0),IDX(keese,1),IDX(keese,2)))
         gc:collect()
        end
       end
      end
      if (enemy == "aquamentus") then
       for boss in ITER(IDX(IDX(scene_controller.this_scene,"enemies"),enemy)) do
        if not (HAS(self.enemies_used,IDX(boss,2))) then
         Aquamentus = IMPORT("bosses").Aquamentus
         self.enemies:append(Aquamentus(IDX(boss,0),IDX(boss,1),IDX(boss,2)))
         gc:collect()
        end
       end
      end
     end
     if (LEN(self.enemies) > 0) then
      NOOP(("Enemies: " .. STR(LEN(self.enemies))))
      for enemy in ITER(self.enemies) do
       if (not (enemy.enemy_type == "zora") and not (enemy.enemy_type == "tektite") and not (enemy.enemy_type == "keese") and not (enemy.enemy_type == "aquamentus")) then
        self:check_for_overlap(scene_controller,enemy)
       end
       NOOP(enemy.enemy_type)
      end
     end
    end
   end
  end
 end
 EnemyController.move_enemies = function(self,scene_controller,player)
  local desired_movement_buffer, enemy, check_for_collisions, jump_directions, check_collision, direction, xmod, ymod, flight_duration, spawn_tile
  desired_movement_buffer = 1
  self.map_to_display = L{}
  for enemy in ITER(self.enemies) do
   if (enemy.enemy_type == "blade") then
    if (EQ(enemy.x,enemy.starting_x) and EQ(enemy.y,enemy.starting_y) and not TRUE(enemy.attacking)) then
     enemy.distance_count = 0
    end
    if not TRUE(enemy.attacking) then
     if (enemy.x > enemy.starting_x) then
      enemy.x = (enemy.x - 1)
     end
     if (enemy.x < enemy.starting_x) then
      enemy.x = (enemy.x + 1)
     end
     if (enemy.y > enemy.starting_y) then
      enemy.y = (enemy.y - 1)
     end
     if (enemy.y < enemy.starting_y) then
      enemy.y = (enemy.y + 1)
     end
    end
    if (not TRUE(enemy.attacking) and (enemy.distance_count == 0)) then
     if EQ((player.playerSprite.x + 4),enemy.x) then
      enemy.attacking = true
      if (player.playerSprite.y > enemy.y) then
       enemy.attacking_direction = "down"
      elseif (player.playerSprite.y < enemy.y) then
       enemy.attacking_direction = "up"
      end
     elseif EQ((player.playerSprite.y + 4),enemy.y) then
      enemy.attacking = true
      if (player.playerSprite.x > enemy.x) then
       enemy.attacking_direction = "right"
      elseif (player.playerSprite.x < enemy.x) then
       enemy.attacking_direction = "left"
      end
     end
    end
    if TRUE(enemy.attacking) then
     if (enemy.attacking_direction == "down") then
      if (enemy.distance_count < enemy.vertical_move_distance) then
       enemy.y = ADD(enemy.y,enemy.move_speed)
       enemy.distance_count = ADD(enemy.distance_count,enemy.move_speed)
      elseif (enemy.distance_count >= enemy.vertical_move_distance) then
       enemy.attacking = false
      end
     elseif (enemy.attacking_direction == "up") then
      if (enemy.distance_count < enemy.vertical_move_distance) then
       enemy.y = (enemy.y - enemy.move_speed)
       enemy.distance_count = ADD(enemy.distance_count,enemy.move_speed)
      elseif (enemy.distance_count >= enemy.vertical_move_distance) then
       enemy.attacking = false
      end
     elseif (enemy.attacking_direction == "right") then
      if (enemy.distance_count < enemy.horizontal_move_distance) then
       enemy.x = ADD(enemy.x,enemy.move_speed)
       enemy.distance_count = ADD(enemy.distance_count,enemy.move_speed)
      elseif (enemy.distance_count >= enemy.horizontal_move_distance) then
       enemy.attacking = false
      end
     elseif (enemy.attacking_direction == "left") then
      if (enemy.distance_count < enemy.horizontal_move_distance) then
       enemy.x = (enemy.x - enemy.move_speed)
       enemy.distance_count = ADD(enemy.distance_count,enemy.move_speed)
      elseif (enemy.distance_count >= enemy.horizontal_move_distance) then
       enemy.attacking = false
      end
     end
    end
    self.map_to_display = L{enemy.map,0,0}
   end
   if (enemy.enemy_type == "aquamentus") then
    enemy:move()
    enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
    self.map_to_display = L{enemy.prespawn_map,enemy.x,enemy.y}
   end
   if TRUE(enemy.frozen) then
    if (enemy.freeze_counter < 40) then
     enemy.frozen = true
     enemy.freeze_counter = (enemy.freeze_counter + 1)
    else
     enemy.freeze_counter = 0
     enemy.frozen = false
    end
   end
   if (self.spawn_counter < self.spawn_time) then
    if (not (enemy.enemy_type == "blade") and not (enemy.enemy_type == "aquamentus")) then
     enemy.prespawn = true
    end
    if (enemy.enemy_type == "zora") then
     if (enemy.spawn_animation_counter < 10) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     elseif (enemy.spawn_animation_counter < 20) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     elseif (enemy.spawn_animation_counter < 30) then
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     else
      self.map_to_display = L{enemy.attack_map,0,0}
      enemy.spawn_animation_counter = 0
      self.spawn_counter = (self.spawn_counter + 1)
     end
    elseif (not (enemy.enemy_type == "blade") and not (enemy.enemy_type == "aquamentus")) then
     self.map_to_display = L{enemy.prespawn_map,0,0}
     self.spawn_counter = (self.spawn_counter + 1)
    end
    if (enemy.enemy_type == "leever") then
     if (enemy.spawn_animation_counter < 10) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     elseif (enemy.spawn_animation_counter < 20) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     elseif (enemy.spawn_animation_counter < 30) then
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
      self.spawn_counter = (self.spawn_counter + 1)
     else
      self.map_to_display = L{enemy.attacking_map_1,0,0}
      enemy.spawn_animation_counter = 0
      self.spawn_counter = (self.spawn_counter + 1)
     end
    elseif (not (enemy.enemy_type == "zora") and not (enemy.enemy_type == "blade") and not (enemy.enemy_type == "aquamentus")) then
     self.map_to_display = L{enemy.prespawn_map,0,0}
     self.spawn_counter = (self.spawn_counter + 1)
    end
   else
    enemy.prespawn = false
    if ((enemy.enemy_type == "octorok") or (enemy.enemy_type == "stalfos") or (enemy.enemy_type == "gel")) then
     if not TRUE(enemy.frozen) then
      enemy.walk_distance = randint(15,25)
      if (((enemy.y % 5) == 0) or ((enemy.x % 5) == 0)) then
       if (enemy.distance_count >= enemy.walk_distance) then
        enemy.facingDirection = choice(enemy.directions)
        enemy.distance_count = 0
       elseif (enemy.enemy_type == "gel") then
        enemy.distance_count = (enemy.distance_count + 5)
       else
        enemy.distance_count = (enemy.distance_count + 1)
       end
      end
      check_for_collisions = function(scene_controller,mod1,mod2,mod3,mod4)
       local collidables, obj
       enemy.isColliding = false
       collidables = ADD(ADD(ADD(ADD(ADD(ADD(scene_controller.walls,scene_controller.bushes),scene_controller.water),scene_controller.barriers),scene_controller.blocks),scene_controller.pushable_blocks),scene_controller.block_locks)
       for obj in ITER(collidables) do
        if (((enemy.x < ADD(obj.x,mod1)) and (ADD(enemy.x,mod2) > obj.x)) and ((obj.y < ADD(enemy.y,mod3)) and (ADD(obj.y,mod4) > enemy.y))) then
         enemy.isColliding = true
         enemy.colliding_wall = obj
         do break end
        end
       end
      end
      if (enemy.facingDirection == "up") then
       check_for_collisions(scene_controller,5,5,5,6)
       if TRUE(enemy.isColliding) then
        enemy.y = (enemy.colliding_wall.y + 5)
        while (enemy.facingDirection == "up") do
         enemy.facingDirection = choice(enemy.directions)
         enemy.isColliding = false
        end
       elseif (enemy.y > 5) then
        if (enemy.enemy_type == "gel") then
         if (enemy.move_buffer > ADD(desired_movement_buffer,randint(10,30))) then
          if not TRUE(enemy.isColliding) then
           enemy.y = (enemy.y - enemy.move_speed)
           enemy.move_buffer = 0
          end
         else
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        elseif (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.y = (enemy.y - enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = choice(enemy.directions)
       end
      elseif (enemy.facingDirection == "down") then
       check_for_collisions(scene_controller,5,5,6,5)
       if TRUE(enemy.isColliding) then
        enemy.y = (enemy.colliding_wall.y - 5)
        while (enemy.facingDirection == "down") do
         enemy.facingDirection = choice(enemy.directions)
         enemy.isColliding = false
        end
       elseif (enemy.y < 30) then
        if (enemy.enemy_type == "gel") then
         if (enemy.move_buffer > ADD(desired_movement_buffer,randint(10,30))) then
          if not TRUE(enemy.isColliding) then
           enemy.y = ADD(enemy.y,enemy.move_speed)
           enemy.move_buffer = 0
          end
         else
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        elseif (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.y = ADD(enemy.y,enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = choice(enemy.directions)
       end
      elseif (enemy.facingDirection == "right") then
       check_for_collisions(scene_controller,5,6,5,5)
       if TRUE(enemy.isColliding) then
        enemy.x = (enemy.colliding_wall.x - 5)
        while (enemy.facingDirection == "right") do
         enemy.facingDirection = choice(enemy.directions)
         enemy.isColliding = false
        end
       elseif (enemy.x < 61) then
        if (enemy.enemy_type == "gel") then
         if (enemy.move_buffer > ADD(desired_movement_buffer,randint(10,30))) then
          if not TRUE(enemy.isColliding) then
           enemy.x = ADD(enemy.x,enemy.move_speed)
           enemy.move_buffer = 0
          end
         else
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        elseif (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.x = ADD(enemy.x,enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = choice(enemy.directions)
       end
      elseif (enemy.facingDirection == "left") then
       check_for_collisions(scene_controller,6,5,5,5)
       if TRUE(enemy.isColliding) then
        enemy.x = (enemy.colliding_wall.x + 5)
        while (enemy.facingDirection == "left") do
         enemy.facingDirection = choice(enemy.directions)
         enemy.isColliding = false
        end
       elseif (enemy.x > 6) then
        if (enemy.enemy_type == "gel") then
         if (enemy.move_buffer > ADD(desired_movement_buffer,randint(10,30))) then
          if not TRUE(enemy.isColliding) then
           enemy.x = (enemy.x - enemy.move_speed)
           enemy.move_buffer = 0
          end
         else
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        elseif (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.x = (enemy.x - enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = choice(enemy.directions)
       end
      end
     end
     if not TRUE(enemy.is_dead) then
      if ((enemy.enemy_type == "stalfos") or (enemy.enemy_type == "gel")) then
       if (enemy.enemy_type == "gel") then
        if (enemy.animation_counter >= 6) then
         self.map_to_display = L{enemy.move_map,0,0}
         enemy.animation_counter = 0
        else
         self.map_to_display = L{enemy.map,1,0}
         enemy.animation_counter = (enemy.animation_counter + 1)
        end
       elseif (enemy.animation_counter >= 2) then
        self.map_to_display = L{enemy.map,0,0}
        enemy.animation_counter = 0
       else
        self.map_to_display = L{enemy.map,1,0}
        enemy.animation_counter = (enemy.animation_counter + 1)
       end
      elseif ((enemy.facingDirection == "up") and (enemy.move_buffer < 1)) then
       self.map_to_display = L{enemy.enemy_up_map,0,0}
      elseif ((enemy.facingDirection == "up") and (enemy.move_buffer >= 1)) then
       self.map_to_display = L{enemy.enemy_up_map_2,0,0}
      elseif ((enemy.facingDirection == "right") and (enemy.move_buffer < 1)) then
       self.map_to_display = L{enemy.enemy_right_map,0,0}
      elseif ((enemy.facingDirection == "right") and (enemy.move_buffer >= 1)) then
       self.map_to_display = L{enemy.enemy_right_map_2,0,0}
      elseif ((enemy.facingDirection == "down") and (enemy.move_buffer < 1)) then
       self.map_to_display = L{enemy.enemy_up_map,0,1}
      elseif ((enemy.facingDirection == "down") and (enemy.move_buffer >= 1)) then
       self.map_to_display = L{enemy.enemy_up_map_2,0,1}
      elseif ((enemy.facingDirection == "left") and (enemy.move_buffer < 1)) then
       self.map_to_display = L{enemy.enemy_right_map,1,0}
      elseif ((enemy.facingDirection == "left") and (enemy.move_buffer >= 1)) then
       self.map_to_display = L{enemy.enemy_right_map_2,1,0}
      end
     end
     display:blit(IDX(self.map_to_display,0),enemy.x,enemy.y,5,5,1,IDX(self.map_to_display,1),IDX(self.map_to_display,2))
    end
    if (enemy.enemy_type == "tektite") then
     jump_directions = L{"left","right"}
     if (enemy.animation_counter >= 10) then
      self.map_to_display = L{enemy.extended_map,0,0}
      enemy.animation_counter = 0
     elseif (enemy.animation_counter <= 5) then
      self.map_to_display = L{enemy.extended_map,0,0}
      enemy.animation_counter = (enemy.animation_counter + 1)
     else
      self.map_to_display = L{enemy.crouched_map,0,0}
      enemy.animation_counter = (enemy.animation_counter + 1)
     end
     if (enemy.is_jumping == false) then
      enemy.jump_counter = randint(0,20)
      enemy.jump_direction = choice(jump_directions)
     end
     if EQ(self.map_to_display,L{enemy.extended_map,0,0}) then
      if not TRUE(enemy.frozen) then
       if ((enemy.jump_counter == 1) and (enemy.is_jumping == false)) then
        enemy.is_jumping = true
        enemy.prejump_x = enemy.x
        enemy.prejump_y = enemy.y
        enemy.jump_x = randint(7,14)
        enemy.jump_y = randint(0,7)
       end
       if TRUE(enemy.is_jumping) then
        if ((enemy.jump_direction == "right") and (enemy.x >= ADD(enemy.prejump_x,enemy.jump_x))) then
         enemy.is_jumping = false
         enemy.apex_reached = false
        end
        if ((enemy.jump_direction == "right") and (enemy.x < ADD(enemy.prejump_x,enemy.jump_x)) and (enemy.x < 66)) then
         enemy.x = (enemy.x + 1)
         if (enemy.x >= 66) then
          enemy.is_jumping = false
          enemy.x = (enemy.x - 1)
         end
        end
        if ((enemy.jump_direction == "left") and (enemy.x <= (enemy.prejump_x - enemy.jump_x))) then
         enemy.is_jumping = false
         enemy.apex_reached = false
        end
        if ((enemy.jump_direction == "left") and (enemy.x > (enemy.prejump_x - enemy.jump_x)) and (enemy.x > 0)) then
         enemy.x = (enemy.x - 1)
         if (enemy.x <= 0) then
          enemy.is_jumping = false
          enemy.x = (enemy.x + 1)
         end
        end
        if ((enemy.y < (enemy.prejump_y - enemy.jump_y)) or (enemy.y <= 5)) then
         enemy.apex_reached = true
        end
        if (enemy.apex_reached == false) then
         if (enemy.y > 5) then
          enemy.y = (enemy.y - 1)
         end
        elseif TRUE(enemy.apex_reached) then
         if (enemy.y < 35) then
          enemy.y = (enemy.y + 1)
         end
        end
       end
      end
     end
    end
    if (enemy.enemy_type == "zora") then
     if (enemy.spawn_animation_counter < 10) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 20) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 30) then
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 70) then
      self.map_to_display = L{enemy.attack_map,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 80) then
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 90) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 100) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     end
    end
    check_collision = function(enemy,scene_controller,direction)
     local collidables, obj
     enemy.isColliding = false
     collidables = ADD(ADD(scene_controller.walls,scene_controller.bushes),scene_controller.water)
     for obj in ITER(collidables) do
      if (direction == "up") then
       if (((enemy.x < (obj.x + 5)) and ((enemy.x + 5) > obj.x)) and ((obj.y < (enemy.y + 5)) and ((obj.y + 6) > enemy.y))) then
        enemy.isColliding = true
        enemy.colliding_wall = obj
        do break end
       end
      elseif (direction == "down") then
       if (((enemy.x < (obj.x + 5)) and ((enemy.x + 5) > obj.x)) and (((obj.y - 1) < (enemy.y + 5)) and ((obj.y + 5) > enemy.y))) then
        enemy.isColliding = true
        enemy.colliding_wall = obj
        do break end
       end
      elseif (direction == "right") then
       if (((enemy.x < (obj.x + 5)) and ((enemy.x + 5) > (obj.x - 1))) and ((obj.y < (enemy.y + 5)) and ((obj.y + 5) > enemy.y))) then
        enemy.isColliding = true
        enemy.colliding_wall = obj
        do break end
       end
      elseif (direction == "left") then
       if (((enemy.x < (obj.x + 6)) and ((enemy.x + 5) > obj.x)) and ((obj.y < (enemy.y + 5)) and ((obj.y + 5) > enemy.y))) then
        enemy.isColliding = true
        enemy.colliding_wall = obj
        do break end
       end
      end
     end
    end
    if (enemy.enemy_type == "leever") then
     if TRUE(enemy.is_buried) then
      if (enemy.distance_count >= enemy.walk_distance) then
       enemy.facingDirection = choice(enemy.directions)
       enemy.distance_count = 0
      else
       enemy.distance_count = (enemy.distance_count + 1)
      end
     elseif not TRUE(enemy.frozen) then
      direction = enemy.facingDirection
      check_collision(enemy,scene_controller,direction)
      if (direction == "up") then
       if TRUE(enemy.isColliding) then
        enemy.y = (enemy.colliding_wall.y + 5)
        enemy.facingDirection = "down"
        enemy.isColliding = false
       elseif (enemy.y > 5) then
        if (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.y = (enemy.y - enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = "down"
       end
      elseif (direction == "down") then
       if TRUE(enemy.isColliding) then
        enemy.y = (enemy.colliding_wall.y - 5)
        enemy.facingDirection = "up"
        enemy.isColliding = false
       elseif (enemy.y < 30) then
        if (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.y = ADD(enemy.y,enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = "up"
       end
      elseif (direction == "right") then
       if TRUE(enemy.isColliding) then
        enemy.x = (enemy.colliding_wall.x - 5)
        enemy.facingDirection = "left"
        enemy.isColliding = false
       elseif (enemy.x < 61) then
        if (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.x = ADD(enemy.x,enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = "left"
       end
      elseif (direction == "left") then
       if TRUE(enemy.isColliding) then
        enemy.x = (enemy.colliding_wall.x + 5)
        enemy.facingDirection = "right"
        enemy.isColliding = false
       elseif (enemy.x > 6) then
        if (enemy.move_buffer < desired_movement_buffer) then
         if not TRUE(enemy.isColliding) then
          enemy.x = (enemy.x - enemy.move_speed)
          enemy.move_buffer = (enemy.move_buffer + 1)
         end
        else
         enemy.move_buffer = 0
        end
       else
        enemy.facingDirection = "right"
       end
      end
     end
     if (enemy.spawn_animation_counter < 10) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 20) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 30) then
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 40) then
      enemy.is_buried = false
      self.map_to_display = L{enemy.attacking_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 45) then
      self.map_to_display = L{enemy.attacking_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 50) then
      self.map_to_display = L{enemy.attacking_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 55) then
      self.map_to_display = L{enemy.attacking_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 60) then
      self.map_to_display = L{enemy.attacking_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 65) then
      self.map_to_display = L{enemy.attacking_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 70) then
      enemy.is_buried = true
      self.map_to_display = L{enemy.surface_map_3,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 80) then
      self.map_to_display = L{enemy.surface_map_2,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 90) then
      self.map_to_display = L{enemy.surface_map_1,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     elseif (enemy.spawn_animation_counter < 100) then
      self.map_to_display = L{enemy.prespawn_map,0,0}
      enemy.spawn_animation_counter = (enemy.spawn_animation_counter + 1)
     end
    end
    if (enemy.enemy_type == "keese") then
     if TRUE(enemy.prespawn) then
      enemy.flight_time = randrange(60,120)
      self.map_to_display = L{enemy.prespawn_map,enemy.x,enemy.y}
     end
     if (enemy.animation_counter >= enemy.attack_speed) then
      if not TRUE(enemy.frozen) then
       enemy.is_flying = true
       enemy.flight_time = randrange(60,120)
       xmod = choice(L{(-1),0,1})
       ymod = choice(L{(-1),0,1})
       if ((xmod > 0) and (enemy.x < 66)) then
        enemy.x = ADD(enemy.x,xmod)
       elseif ((xmod < 0) and (enemy.x > 1)) then
        enemy.x = ADD(enemy.x,xmod)
       end
       if ((ymod > 0) and (enemy.y < 35)) then
        enemy.y = ADD(enemy.y,ymod)
       elseif ((ymod < 0) and (enemy.y > 5)) then
        enemy.y = ADD(enemy.y,ymod)
       end
       enemy.animation_counter = (enemy.animation_counter + 1)
       flight_duration = ADD(enemy.attack_speed,enemy.flight_time)
       if (enemy.animation_counter >= flight_duration) then
        enemy.is_flying = false
        enemy.animation_counter = 0
        enemy.flight_time = randrange(60,120)
        enemy.attack_speed = randrange(20,40)
       end
      end
      if (enemy.fly_counter == 0) then
       self.map_to_display = L{enemy.flap1_map,enemy.x,enemy.y}
       enemy.fly_counter = 1
      else
       self.map_to_display = L{enemy.flap2_map,enemy.x,enemy.y}
       enemy.fly_counter = 0
      end
     else
      enemy.animation_counter = (enemy.animation_counter + 1)
      self.map_to_display = L{enemy.prespawn_map,enemy.x,enemy.y}
     end
    end
   end
   if ((enemy.enemy_type == "zora") or (enemy.enemy_type == "aquamentus")) then
    if (enemy.spawn_animation_counter >= 100) then
     if not TRUE(enemy.frozen) then
      enemy.magic = L{}
      if (enemy.enemy_type == "zora") then
       spawn_tile = choice(scene_controller.water)
       enemy.x = spawn_tile.x
       enemy.y = spawn_tile.y
      end
      enemy.spawn_animation_counter = 0
      enemy.has_fired = false
     end
    else
     display:blit(IDX(self.map_to_display,0),enemy.x,enemy.y,5,5,(-1),IDX(self.map_to_display,1),IDX(self.map_to_display,2))
    end
   end
   if (enemy.enemy_type == "leever") then
    if (enemy.spawn_animation_counter >= 100) then
     if not TRUE(enemy.frozen) then
      enemy.x = randrange(11,56,5)
      enemy.y = randrange(10,25,5)
      self:check_for_overlap(scene_controller,enemy)
      enemy.spawn_animation_counter = 0
     end
    else
     display:blit(IDX(self.map_to_display,0),enemy.x,enemy.y,5,5,1,IDX(self.map_to_display,1),IDX(self.map_to_display,2))
    end
   end
   if (enemy.enemy_type == "aquamentus") then
    display:blitWithMask(IDX(self.map_to_display,0),enemy.x,enemy.y,10,10,1,IDX(self.map_to_display,1),IDX(self.map_to_display,2),enemy.prespawn_mask)
   else
    display:blit(IDX(self.map_to_display,0),enemy.x,enemy.y,5,5,1,IDX(self.map_to_display,1),IDX(self.map_to_display,2))
   end
  end
 end
 EnemyController.attack = function(self,player)
  local enemy, rock, rock_index, magic
  for enemy in ITER(self.enemies) do
   if (enemy.prespawn == false) then
    if not TRUE(enemy.frozen) then
     if (enemy.enemy_type == "octorok") then
      enemy.attack_counter = randint(0,200)
      if (enemy.attack_counter >= enemy.attack_speed) then
       enemy.move_speed = 0
       if EQ(enemy.rocks,L{}) then
        enemy.rocks:append(Rock(enemy))
       end
      end
      for rock in ITER(enemy.rocks) do
       rock:move()
       display:drawSprite(rock.rock_sprite)
       if (rock.timer > rock.lifespan) then
        rock.parent_enemy.move_speed = 1
        rock_index = enemy.rocks:index(rock)
        DEL(enemy.rocks,rock_index)
        rock.timer = 0
       end
      end
     end
     if ((enemy.enemy_type == "zora") or (enemy.enemy_type == "aquamentus")) then
      if not TRUE(enemy.has_fired) then
       if (enemy.spawn_animation_counter >= 40) then
        if EQ(enemy.magic,L{}) then
         if (enemy.enemy_type == "aquamentus") then
          enemy.magic:append(Magic(enemy,(player.playerSprite.x - 5),player.playerSprite.y))
          enemy.magic:append(Magic(enemy,(player.playerSprite.x - 5),(player.playerSprite.y + 15)))
          enemy.magic:append(Magic(enemy,(player.playerSprite.x - 5),(player.playerSprite.y - 15)))
         else
          enemy.magic:append(Magic(enemy,player.playerSprite.x,player.playerSprite.y))
         end
        end
       end
       for magic in ITER(enemy.magic) do
        magic:move()
        display:drawSprite(magic.magic_sprite)
       end
      end
     end
    end
   end
  end
 end
 EnemyController.display_loot = function(self,my_player,enemy_controller,display)
  local loot, this_loot_index, loot_index
  for loot in ITER(self.loot) do
   this_loot_index = self.loot:index(loot)
   if not TRUE(loot.destroyed) then
    loot:display_loot(display)
   elseif TRUE(loot.destroyed) then
    loot.destroyed = false
    loot_index = self.loot:index(loot)
    DEL(self.loot,loot_index)
   end
  end
  if (LEN(self.loot) == 0) then
   self.loot = L{}
  end
  for loot in ITER(self.loot) do
   if ((((my_player.playerSprite.x + 4) < (loot.x + 5)) and ((my_player.playerSprite.x + 9) > loot.x)) and ((loot.y < (my_player.playerSprite.y + 9)) and ((loot.y + 5) > (my_player.playerSprite.y + 4)))) then
    loot_index = enemy_controller.loot:index(loot)
    if ((loot.loot_type == "heart") and (my_player.hearts >= my_player.max_hearts)) then
     DEL(self.loot,loot_index)
    end
    if ((loot.loot_type == "heart") and EQ(my_player.hearts,(my_player.max_hearts - 1))) then
     DEL(self.loot,loot_index)
     my_player.hearts = (my_player.hearts + 1)
    end
    if ((loot.loot_type == "heart") and (my_player.hearts <= (my_player.max_hearts - 2))) then
     DEL(self.loot,loot_index)
     my_player.hearts = (my_player.hearts + 2)
    end
    if ((loot.loot_type == "rupee") and (my_player.rupees < 999)) then
     DEL(self.loot,loot_index)
     my_player.rupees = (my_player.rupees + 1)
     my_player.rupees_text = STR(my_player.rupees)
    end
    if ((loot.loot_type == "bigrupee") and (my_player.rupees < 994)) then
     DEL(self.loot,loot_index)
     my_player.rupees = (my_player.rupees + 5)
     my_player.rupees_text = STR(my_player.rupees)
    end
    if ((loot.loot_type == "bomb") and (my_player.bombs < 9)) then
     DEL(self.loot,loot_index)
     my_player.bombs = (my_player.bombs + 1)
     my_player.bombs_text = STR(my_player.bombs)
    else
     loot.destroyed = true
    end
   end
  end
 end
 return {Sprite=Sprite, display=display, gc=gc, path=path, choice=choice, randrange=randrange, randint=randint, Octorok=Octorok, Tektite=Tektite, Zora=Zora, Leever=Leever, Stalfos=Stalfos, Keese=Keese, Gel=Gel, Blade=Blade, Rock=Rock, Magic=Magic, EnemyController=EnemyController}
end
MODULES["fonthandler"] = function()
 local display, FontHandler
 display = IMPORT("thumby").display
 FontHandler = CLASS()
 FontHandler.__init__ = function(self)
  local number, char, indv_char, char_map
  self.space = BA(L{7,7,7,7})
  self.letters_white_raw = ADD(self.space,BA(L{6,1,6,0,7,7,6,0,2,5,5,0,7,5,2,0,7,6,4,0,7,3,1,0,7,5,6,0,7,2,7,0,0,7,0,0,6,4,7,0,7,2,5,0,7,4,4,0,7,3,7,0,7,1,6,0,2,5,2,0,7,3,3,0,2,5,6,0,7,3,6,0,4,7,1,0,1,7,1,0,7,4,7,0,3,4,3,0,7,6,7,0,5,2,5,0,3,6,3,0,1,7,4,0,7,5,7,0,1,7,0,0,1,7,4,0,1,3,6,0,3,2,7,0,4,7,1,0,7,6,6,0,1,1,7,0,6,7,6,0,3,3,7,0}))
  self.letters_raw = ADD(self.space,BA(L{1,6,1,7,0,0,1,7,5,2,2,7,0,2,5,7,0,1,3,7,0,4,6,7,0,2,1,7,0,5,0,7,7,0,7,7,1,3,0,7,0,5,2,7,0,3,3,7,0,4,0,7,0,6,1,7,5,2,5,7,0,4,4,7,5,2,1,7,0,4,1,7,3,0,6,7,6,0,6,7,0,3,0,7,4,3,4,7,0,1,0,7,2,5,2,7,4,1,4,7,6,0,3,7,0,2,0,7,6,0,7,7,6,0,3,7,6,4,1,7,4,5,0,7,3,0,6,7,0,1,1,7,6,6,0,7,1,0,1,7,4,4,0,7}))
  self.letter_maps = L{}
  self.white_letter_maps = L{}
  self.chunk_size = 3
  self.count = 0
  self.this_letter_map = L{}
  self.this_white_letter_map = L{}
  for number in ITER(self.letters_raw) do
   if (self.count < self.chunk_size) then
    self.this_letter_map:append(number)
    self.count = (self.count + 1)
   else
    self.letter_maps:append(self.this_letter_map)
    self.this_letter_map = L{}
    self.count = 0
   end
  end
  for number in ITER(self.letters_white_raw) do
   if (self.count < self.chunk_size) then
    self.this_white_letter_map:append(number)
    self.count = (self.count + 1)
   else
    self.white_letter_maps:append(self.this_white_letter_map)
    self.this_white_letter_map = L{}
    self.count = 0
   end
  end
  self.font_index = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
  self.letter_dict = DICT_((function() local r=L{} for x_ in ITER(ENUM(self.font_index)) do local position, char = IDX(x_,0), IDX(x_,1) r[#r+1]=L{char,position} end return r end)())
  self.alphabet = D{}
  self.white_alphabet = D{}
  for char in ITER(self.letter_dict) do
   indv_char = IDX(self.letter_dict,char)
   char_map = IDX(self.letter_maps,indv_char)
   self.alphabet:update(D{[char]=BA(char_map)})
  end
  for char in ITER(self.letter_dict) do
   indv_char = IDX(self.letter_dict,char)
   char_map = IDX(self.white_letter_maps,indv_char)
   self.white_alphabet:update(D{[char]=BA(char_map)})
  end
 end
 FontHandler.write = function(self,text,x,y)
  local character, char_to_print
  text = text:upper()
  for character in ITER(text) do
   char_to_print = IDX(self.alphabet,character)
   display:blit(char_to_print,x,y,3,3,1,0,0)
   x = (x + 4)
  end
 end
 FontHandler.write_white = function(self,text,x,y)
  local character, char_to_print
  text = text:upper()
  for character in ITER(text) do
   char_to_print = IDX(self.white_alphabet,character)
   display:blit(char_to_print,x,y,3,3,(-1),0,0)
   x = (x + 4)
  end
 end
 return {display=display, FontHandler=FontHandler}
end
MODULES["hudcontroller"] = function()
 local buttonA, buttonB, buttonU, buttonL, buttonR, display, HudController
 buttonA = IMPORT("thumby").buttonA
 buttonB = IMPORT("thumby").buttonB
 buttonU = IMPORT("thumby").buttonU
 buttonL = IMPORT("thumby").buttonL
 buttonR = IMPORT("thumby").buttonR
 display = IMPORT("thumby").display
 HudController = CLASS()
 HudController.__init__ = function(self,my_player)
  self.rupees = STR(my_player.rupees)
  self.dash_map = BA(L{1,1})
  self.keys = STR(my_player.keys)
  self.bombs = STR(my_player.bombs)
  self.blink_timer = 0
  self.y_height = 1
  self.is_paused = false
  self.menu_x = 1
  self.menu_y = (-35)
  self.deployed = false
  self.retracted = true
  self.menu_speed = 1
  self.cursor_height = 2
  self.cursor_blink = 0
  self.cursor_x = 44
  self.cursor_y = (self.y_height - 34)
  self.collected_items = L{"boomerang","bombs","bow"}
  self.cursor_selection = ""
 end
 HudController.display_cursor = function(self,my_player)
  local cursor_map, cursor_blink_map, cursor_xy
  cursor_map = BA(L{99,65,0,0,0,65,99})
  cursor_blink_map = BA(L{0,0,0,0,0,0,0})
  if TRUE(buttonR:justPressed()) then
   display:blit(cursor_blink_map,self.cursor_x,self.cursor_height,7,7,1,0,0)
   if (self.cursor_x <= 61) then
    self.cursor_x = (self.cursor_x + 6)
   else
    self.cursor_x = 44
    if EQ(self.cursor_height,(self.y_height - 34)) then
     self.cursor_height = (self.y_height - 28)
    else
     self.cursor_height = (self.y_height - 34)
    end
   end
  elseif TRUE(buttonL:justPressed()) then
   display:blit(cursor_blink_map,self.cursor_x,self.cursor_height,7,7,1,0,0)
   if not (self.cursor_x <= 44) then
    self.cursor_x = (self.cursor_x - 6)
   else
    self.cursor_x = 62
    if EQ(self.cursor_height,(self.y_height - 34)) then
     self.cursor_height = (self.y_height - 28)
    else
     self.cursor_height = (self.y_height - 34)
    end
   end
  end
  if (self.cursor_blink >= 20) then
   self.cursor_blink = 0
  elseif (self.cursor_blink > 10) then
   display:blit(cursor_blink_map,self.cursor_x,self.cursor_height,7,7,1,0,0)
   self.cursor_blink = (self.cursor_blink + 1)
  else
   display:blit(cursor_map,self.cursor_x,self.cursor_height,7,7,0,0,0)
   self.cursor_blink = (self.cursor_blink + 1)
  end
  cursor_xy = L{self.cursor_x,self.cursor_height}
  if EQ(IDX(cursor_xy,1),(self.y_height - 34)) then
   if (IDX(cursor_xy,0) == 50) then
    self.cursor_selection = "bombs"
   elseif (IDX(cursor_xy,0) == 44) then
    self.cursor_selection = "boomerang"
   elseif (IDX(cursor_xy,0) == 56) then
    self.cursor_selection = "bow"
   else
    self.cursor_selection = ""
   end
  end
  if EQ(IDX(cursor_xy,1),(self.y_height - 28)) then
   self.cursor_selection = ""
  end
  if (HAS(self.collected_items,self.cursor_selection)) then
   my_player.active_item = self.cursor_selection
  end
 end
 HudController.display_hearts = function(self,my_player)
  local heart_map, blank_map, current_hearts
  display:drawFilledRectangle(0,(self.y_height - 1),71,5,0)
  heart_map = BA(L{3,6,3})
  blank_map = BA(L{0,0,0})
  if (my_player.hearts <= 3) then
   if (self.blink_timer >= 20) then
    self.blink_timer = 0
   elseif (self.blink_timer > 10) then
    display:blit(heart_map,51,self.y_height,3,3,1,0,0)
    self.blink_timer = (self.blink_timer + 1)
   else
    display:blit(heart_map,51,self.y_height,3,3,0,0,0)
    self.blink_timer = (self.blink_timer + 1)
   end
  else
   display:blit(heart_map,51,self.y_height,3,3,0,0,0)
  end
  current_hearts = (my_player.hearts / 2)
  if (current_hearts > 0) then
   display:setPixel(56,self.y_height,1)
  end
  if (current_hearts > 1) then
   display:setPixel(58,self.y_height,1)
  end
  if (current_hearts > 2) then
   display:setPixel(60,self.y_height,1)
  end
  if (current_hearts > 3) then
   display:setPixel(62,self.y_height,1)
  end
  if (current_hearts > 4) then
   display:setPixel(64,self.y_height,1)
  end
  if (current_hearts > 5) then
   display:setPixel(66,self.y_height,1)
  end
  if (current_hearts > 6) then
   display:setPixel(68,self.y_height,1)
  end
  if (current_hearts > 7) then
   display:setPixel(70,self.y_height,1)
  end
  if (current_hearts > 8) then
   display:setPixel(56,self.y_height,1)
  end
  if (current_hearts > 9) then
   display:setPixel(58,(self.y_height + 2),1)
  end
  if (current_hearts > 10) then
   display:setPixel(60,(self.y_height + 2),1)
  end
  if (current_hearts > 11) then
   display:setPixel(62,(self.y_height + 2),1)
  end
  if (current_hearts > 12) then
   display:setPixel(64,(self.y_height + 2),1)
  end
  if (current_hearts > 13) then
   display:setPixel(66,(self.y_height + 2),1)
  end
  if (current_hearts > 14) then
   display:setPixel(68,(self.y_height + 2),1)
  end
  if (current_hearts > 15) then
   display:setPixel(70,(self.y_height + 2),1)
  end
 end
 HudController.display_rupees = function(self,font_handler,my_player)
  local rupee_map
  self.rupees = my_player.rupees_text
  rupee_map = BA(L{6,7,3})
  display:blit(rupee_map,1,self.y_height,3,3,0,0,0)
  display:blit(self.dash_map,5,(self.y_height + 1),2,1,0,0,0)
  font_handler:write_white(self.rupees,8,self.y_height)
 end
 HudController.display_keys = function(self,font_handler,my_player)
  local key_map
  self.keys = STR(my_player.keys)
  key_map = BA(L{6,2,2,5,7})
  display:blit(key_map,22,self.y_height,5,3,0,0,0)
  display:blit(self.dash_map,28,(self.y_height + 1),2,1,0,0,0)
  font_handler:write_white(self.keys,31,self.y_height)
 end
 HudController.display_bombs = function(self,font_handler,my_player)
  local bomb_map
  self.bombs = STR(my_player.bombs)
  bomb_map = BA(L{6,6,1})
  display:blit(bomb_map,37,self.y_height,3,3,0,0,0)
  display:blit(self.dash_map,41,(self.y_height + 1),2,1,0,0,0)
  font_handler:write_white(self.bombs,44,self.y_height)
 end
 HudController.display_items = function(self)
  local item
  for item in ITER(self.collected_items) do
   if (item == "boomerang") then
    display:blit(BA(L{0,4,10,17,0}),45,(self.y_height - 33),5,5,(-1),0,0)
    if (self.cursor_selection == "boomerang") then
     display:blit(BA(L{0,8,28,54,34,0,0}),11,(self.y_height - 29),7,7,(-1),0,0)
    end
   end
   if (item == "bombs") then
    display:blit(BA(L{0,28,30,29,0}),51,(self.y_height - 33),5,5,(-1),0,0)
    if (self.cursor_selection == "bombs") then
     display:blit(BA(L{0,24,60,62,61,24,0}),11,(self.y_height - 29),7,7,(-1),0,0)
    end
   end
   if (item == "bow") then
    display:blit(BA(L{0,31,17,14,0}),57,(self.y_height - 33),5,5,(-1),0,0)
    if (self.cursor_selection == "bow") then
     display:blit(BA(L{0,0,127,65,34,28,0}),11,(self.y_height - 29),7,7,(-1),0,0)
    end
   end
   if (self.cursor_selection == "") then
    display:blit(BA(L{0,0,0,0,0,0,0}),11,(self.y_height - 29),7,7,(-1),0,0)
   end
  end
 end
 HudController.pause_game = function(self,font_handler,my_player)
  local menu_map
  menu_map = BA(L{0,0,0,10,14,10,0,14,2,140,64,70,72,70,64,78,76,136,0,14,2,12,0,2,14,2,0,14,10,14,0,14,6,12,0,6,12,6,0,0,0,0,252,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,2,252,0,0,0,0,0,0,0,0,0,0,63,64,64,64,64,64,64,64,63,0,0,0,0,0,0,0,0,0,0,0,0,0,0,128,64,32,144,32,64,128,0,0,0,127,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,128,127,0,0,0,0,238,200,238,0,168,238,162,0,46,236,40,0,224,64,224,0,0,0,0,0,0,128,64,32,144,72,36,18,9,4,2,1,0,1,2,4,9,18,36,72,144,32,64,128,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,14,14,12,0,0,0,0,0,0,0,0,0,0,0,0,0,0,40,236,42,9,232,106,203,10,170,234,170,10,234,106,42,10,234,170,234,10,234,106,202,10,235,170,168,9,234,204,136,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0})
  if (TRUE(buttonA:pressed()) and TRUE(buttonB:pressed()) and TRUE(buttonU:pressed())) then
   self.is_paused = true
   NOOP("Paused")
  end
  while TRUE(self.is_paused) do
   if not TRUE(self.deployed) then
    while (self.menu_y < 0) do
     display:fill(0)
     self.menu_y = ADD(self.menu_y,self.menu_speed)
     self.y_height = ADD(self.y_height,self.menu_speed)
     display:blit(menu_map,self.menu_x,self.menu_y,70,35,(-1),0,0)
     display:drawFilledRectangle(0,(self.y_height - 1),71,5,0)
     self:display_hearts(my_player)
     self:display_rupees(font_handler,my_player)
     self:display_keys(font_handler,my_player)
     self:display_bombs(font_handler,my_player)
     display:update()
    end
    self.deployed = true
    self.retracted = false
    NOOP(self.y_height)
   end
   if (TRUE(buttonA:pressed()) and TRUE(buttonB:pressed()) and TRUE(buttonU:pressed()) and not TRUE(self.retracted)) then
    if not TRUE(self.retracted) then
     while (self.menu_y > (-35)) do
      display:fill(0)
      self.menu_y = (self.menu_y - self.menu_speed)
      self.y_height = (self.y_height - self.menu_speed)
      display:blit(menu_map,self.menu_x,self.menu_y,70,35,(-1),0,0)
      display:drawFilledRectangle(0,(self.y_height - 1),71,5,0)
      self:display_hearts(my_player)
      self:display_rupees(font_handler,my_player)
      self:display_keys(font_handler,my_player)
      self:display_bombs(font_handler,my_player)
      display:update()
     end
     self.deployed = false
     self.retracted = true
     self.is_paused = false
     NOOP("Unpaused")
    end
   end
   self:display_hearts(my_player)
   self:display_rupees(font_handler,my_player)
   self:display_keys(font_handler,my_player)
   self:display_bombs(font_handler,my_player)
   self:display_cursor(my_player)
   self:display_items()
   display:update()
  end
 end
 return {buttonA=buttonA, buttonB=buttonB, buttonU=buttonU, buttonL=buttonL, buttonR=buttonR, display=display, HudController=HudController}
end
MODULES["items"] = function()
 local Sprite, Heart_Container
 Sprite = IMPORT("thumby").Sprite
 Heart_Container = CLASS()
 Heart_Container.__init__ = function(self,x,y,identity)
  self.x = x
  self.y = y
  self.identity = identity
  self.item_type = "heartcontainer"
  self.item = BA(L{25,22,13,22,25})
  self.sprite = Sprite(5,5,self.item,self.x,self.y,1,nil,nil)
 end
 return {Sprite=Sprite, Heart_Container=Heart_Container}
end
MODULES["musicplayer"] = function()
 local audio, MusicPlayer
 audio = IMPORT("thumby").audio
 MusicPlayer = CLASS()
 MusicPlayer.__init__ = function(self)
  self.song = L{L{523,500,20},L{523,250,2},L{523,250,2},L{523,250,2},L{523,250,2},L{523,500,5},L{466,500,2},L{523,500,12},L{523,250,2},L{523,250,2},L{523,250,2},L{523,250,2},L{523,500,5},L{466,500,2},L{523,500,12},L{523,250,2},L{523,250,2},L{523,250,2},L{523,250,2},L{523,500,5},L{392,250,2},L{392,250,2},L{392,250,4},L{392,250,2},L{392,250,2},L{392,250,4},L{392,250,2},L{392,250,2},L{392,250,4},L{392,250,4},L{523,500,12},L{392,250,12},L{523,250,2},L{523,250,2},L{587,250,2},L{659,250,2},L{698,250,2},L{783,500,20},L{783,250,2},L{783,250,2},L{831,250,2},L{932,250,2},L{1046,500,20},L{1046,250,2},L{1046,250,2},L{1046,250,2},L{932,250,2},L{831,250,2},L{932,250,5},L{831,250,2},L{783,500,20}}
  self.note_count = 0
  self.frequency_count = 0
  self.duration_count = 1
  self.frames_to_play = 2
  self.frame_count = 0
 end
 MusicPlayer.play_song = function(self)
  if pcall(function()
   if (self.frame_count < self.frames_to_play) then
    self.frames_to_play = IDX(IDX(self.song,self.note_count),2)
    audio:play(IDX(IDX(self.song,self.note_count),self.frequency_count),IDX(IDX(self.song,self.note_count),self.duration_count))
    self.frame_count = (self.frame_count + 1)
   else
    audio:stop()
    self.note_count = (self.note_count + 1)
    self.frame_count = 0
   end
  end) then
  else
   self.note_count = 0
  end
 end
 return {audio=audio, MusicPlayer=MusicPlayer}
end
MODULES["player"] = function()
 local randrange, sleep, path, Sword, Boomerang, Bomb, Loot, Player
 randrange = IMPORT("random").randrange
 sleep = IMPORT("time").sleep
 path = IMPORT("sys").path
 path:append("/Games/Thelda")
 Sword = CLASS()
 Sword.__init__ = function(self,direction,x,y,enemy_controller,thumby)
  self.sword = true
  self.x = x
  self.y = y
  self.direction = direction
  self.speed = 3
  self.timer = 0
  self.lifespan = 30
  self.interval = 12
  self.dying = false
  self.animation_counter = 0
  self.has_hit = false
  self.item = BA(L{31,23,0,23,31})
  self.sword_right = BA(L{27,17,27,27,27})
  self.sword_up = BA(L{31,23,0,23,31})
  self.sword_flash = BA(L{31,31,31,31,31})
  self.death_map_1 = BA(L{255,255,255,255,255,159,223,255,223,159,255,255,255,255,255,127,127,127,127,127,124,125,127,125,124,127,127,127,127,127})
  self.death_map_2 = BA(L{255,255,243,251,255,255,255,255,255,255,255,251,243,255,255,127,127,103,111,127,127,127,127,127,127,127,111,103,127,127})
  self.death_map_3 = BA(L{252,254,255,255,255,255,255,255,255,255,255,255,255,254,252,31,63,127,127,127,127,127,127,127,127,127,127,127,63,31})
  self.death_sprite = thumby.Sprite(15,15,ADD(ADD(self.death_map_1,self.death_map_2),self.death_map_3),(self.x - 5),(self.y - 5),1,nil,nil)
  self.sprite = thumby.Sprite(5,5,self.sword_up,self.x,self.y,1,nil,nil)
  self.sword_sprite = thumby.Sprite(5,5,self.sword_up,self.x,self.y,1,nil,nil)
 end
 Sword.process_hit = function(self,enemy,thumby)
  thumby.audio:playBlocking(392,50)
  thumby.audio:play(523,150)
  enemy.health = (enemy.health - 1)
  self.has_hit = true
  self.timer = self.lifespan
 end
 Sword.move = function(self,enemy_controller,thumby)
  local enemy
  if (self.direction == "up") then
   self.sword_sprite = thumby.Sprite(5,5,ADD(self.sword_up,self.sword_flash),self.x,(self.y - 4),1,nil,nil)
   self.sword_sprite:setFrame(self.timer)
   thumby.display:drawSprite(self.sword_sprite)
   self.y = (self.y - self.speed)
  elseif (self.direction == "down") then
   self.sword_sprite = thumby.Sprite(5,5,ADD(self.sword_up,self.sword_flash),self.x,(self.y + 4),1,0,1)
   self.sword_sprite:setFrame(self.timer)
   thumby.display:drawSprite(self.sword_sprite)
   self.y = ADD(self.y,self.speed)
  elseif (self.direction == "right") then
   self.sword_sprite = thumby.Sprite(5,5,ADD(self.sword_right,self.sword_flash),(self.x + 4),self.y,1,nil,nil)
   self.sword_sprite:setFrame(self.timer)
   thumby.display:drawSprite(self.sword_sprite)
   self.x = ADD(self.x,self.speed)
  elseif (self.direction == "left") then
   self.sword_sprite = thumby.Sprite(5,5,ADD(self.sword_right,self.sword_flash),(self.x - 4),self.y,1,1,0)
   self.sword_sprite:setFrame(self.timer)
   thumby.display:drawSprite(self.sword_sprite)
   self.x = (self.x - self.speed)
  end
  self.timer = (self.timer + 1)
  for enemy in ITER(enemy_controller.enemies) do
   if not TRUE(self.has_hit) then
    if (((self.x < (enemy.x + 5)) and ((self.x + 5) > enemy.x)) and ((enemy.y < (self.y + 5)) and ((enemy.y + 5) > self.y))) then
     if (enemy.enemy_type == "leever") then
      if not TRUE(enemy.is_buried) then
       self:process_hit(enemy,thumby)
      end
     elseif not (enemy.enemy_type == "blade:") then
      self:process_hit(enemy,thumby)
     end
    end
   end
  end
 end
 Sword.display_death_sprite = function(self,thumby)
  self.death_sprite = thumby.Sprite(15,15,ADD(ADD(ADD(ADD(ADD(self.death_map_1,self.death_map_1),self.death_map_2),self.death_map_2),self.death_map_3),self.death_map_3),(self.x - 5),(self.y - 5),1,nil,nil)
  self.death_sprite:setFrame(self.animation_counter)
  thumby.display:drawSprite(self.death_sprite)
  self.animation_counter = (self.animation_counter + 1)
 end
 Boomerang = CLASS()
 Boomerang.__init__ = function(self,playerSprite,direction,display)
  self.x = (playerSprite.x + 4)
  self.y = (playerSprite.y + 4)
  self.item_type = "boomerang"
  self.direction = direction
  self.animation_counter = 0
  self.lifespan = 10
  self.lifecounter = 0
  self.playerx = (playerSprite.x + 4)
  self.playery = (playerSprite.y + 4)
  self.speed = 2
 end
 Boomerang.move = function(self,display,playerSprite,items)
  local mx, my
  mx = int
  my = int
  if not (self.lifecounter > self.lifespan) then
   if ((self.x >= 0) and (self.x < 71) and (self.y >= 5) and (self.y < 40)) then
    if (self.direction == "up") then
     mx = 0
     my = (-2)
    elseif (self.direction == "down") then
     mx = 0
     my = 2
    elseif (self.direction == "right") then
     mx = 2
     my = 0
    elseif (self.direction == "left") then
     mx = (-2)
     my = 0
    elseif (self.direction == "NW") then
     mx = (-2)
     my = (-2)
    elseif (self.direction == "SW") then
     mx = (-2)
     my = 2
    elseif (self.direction == "NE") then
     mx = 2
     my = (-2)
    elseif (self.direction == "SE") then
     mx = 2
     my = 2
    else
     mx = 0
     my = 0
    end
    self.x = ADD(self.x,mx)
    self.y = ADD(self.y,my)
   end
  else
   self.playerx = (playerSprite.x + 4)
   self.playery = (playerSprite.y + 4)
   self.dir = L{(self.playerx - self.x),(self.playery - self.y)}
   self.length = ADD(math.abs(IDX(self.dir,0)),math.abs(IDX(self.dir,1)))
   self.dir = L{(IDX(self.dir,0) / self.length),(IDX(self.dir,1) / self.length)}
   self.x = ROUND(ADD(self.x,(IDX(self.dir,0) * self.speed)))
   self.y = ROUND(ADD(self.y,(IDX(self.dir,1) * self.speed)))
  end
  if (self.animation_counter == 0) then
   display:blit(BA(L{31,17,29,29,31}),self.x,self.y,5,5,1,0,0)
   self.animation_counter = (self.animation_counter + 1)
  elseif (self.animation_counter == 1) then
   display:blit(BA(L{31,17,29,29,31}),self.x,self.y,5,5,1,0,1)
   self.animation_counter = (self.animation_counter + 1)
  elseif (self.animation_counter == 2) then
   display:blit(BA(L{31,17,29,29,31}),self.x,self.y,5,5,1,1,1)
   self.animation_counter = (self.animation_counter + 1)
  elseif (self.animation_counter >= 3) then
   display:blit(BA(L{31,17,29,29,31}),self.x,self.y,5,5,1,1,0)
   self.animation_counter = 0
  end
 end
 Bomb = CLASS()
 Bomb.__init__ = function(self,x,y)
  self.item_type = "bomb"
  self.x = x
  self.y = y
  self.timer = 0
  self.exploding = false
 end
 Bomb.explode = function(self,display)
  self.exploding = true
  if (self.timer == 40) then
   display:blit(BA(L{255,255,255,255,143,239,47,191,47,239,143,255,255,255,255,127,127,127,127,120,123,122,126,122,123,120,127,127,127,127}),(self.x - 5),(self.y - 5),15,15,1,0,0)
   self.timer = (self.timer + 1)
  elseif (self.timer == 41) then
   display:blit(BA(L{255,225,125,101,245,223,191,231,191,223,245,101,125,225,255,127,67,95,83,87,125,126,115,126,125,87,83,95,67,127}),(self.x - 5),(self.y - 5),15,15,1,0,0)
   self.timer = (self.timer + 1)
  elseif (self.timer == 42) then
   display:blit(BA(L{224,126,114,250,238,223,255,249,255,223,238,250,114,126,224,3,63,39,47,59,125,127,79,127,125,59,47,39,63,3}),(self.x - 5),(self.y - 5),15,15,1,0,0)
   self.timer = (self.timer + 1)
   self.exploding = false
  end
 end
 Loot = CLASS()
 Loot.__init__ = function(self,x,y,type_of_loot,thumby)
  self.x = x
  self.y = y
  self.loot_type = type_of_loot
  self.heart_drop_map = BA(L{31,25,19,25,31})
  self.rupee_drop_map = BA(L{31,17,14,17,31})
  self.bigrupee_drop_map = BA(L{31,17,0,17,31})
  self.bomb_drop_map = BA(L{31,3,1,2,30})
  self.loot_flash = BA(L{31,31,31,31,31})
  self.timer = 0
  self.lifespan = 100
  self.destroyed = false
  self.sprite = thumby.Sprite(5,5,self.heart_drop_map,self.x,self.y,1,nil,nil)
  if (self.loot_type == "none") then
   self.sprite = thumby.Sprite(5,5,self.loot_flash,self.x,self.y,1,nil,nil)
   self.destroyed = true
  end
  if (self.loot_type == "heart") then
   self.sprite = thumby.Sprite(5,5,self.heart_drop_map,self.x,self.y,1,nil,nil)
  end
  if (self.loot_type == "rupee") then
   self.sprite = thumby.Sprite(5,5,self.rupee_drop_map,self.x,self.y,1,nil,nil)
  end
  if (self.loot_type == "bigrupee") then
   self.sprite = thumby.Sprite(5,5,self.bigrupee_drop_map,self.x,self.y,1,nil,nil)
  end
  if (self.loot_type == "bomb") then
   self.sprite = thumby.Sprite(5,5,self.bomb_drop_map,self.x,self.y,1,nil,nil)
  end
 end
 Loot.display_loot = function(self,display)
  if (self.timer < self.lifespan) then
   display:drawSprite(self.sprite)
   self.timer = (self.timer + 1)
  else
   self.loot_type = "none"
   self.destroyed = true
  end
 end
 Player = CLASS()
 Player.__init__ = function(self,enemy_controller,scene_controller,thumby,savedata)
  self.hearts = IDX(savedata,0)
  self.rupees = IDX(savedata,2)
  self.keys = IDX(savedata,3)
  self.bombs = IDX(savedata,4)
  self.max_hearts = IDX(savedata,1)
  self.rupees_text = STR(self.rupees)
  self.keys_text = STR(self.keys)
  self.bombs_text = STR(self.bombs)
  self.loot_types = L{"heart","rupee","bigrupee","bomb","none"}
  self.loot_randomizer = int
  self.type_of_loot = int
  self.facingDirection = ""
  self.isColliding = false
  self.colliding_wall = nil
  self.inCave = false
  self.entranceCoords = L{0,0}
  self.isTransitioning = false
  self.enemyCollision = false
  self.enemyCollisionBuffer = 20
  self.swinging = false
  self.swing_counter = 0
  self.sword_projectile = L{}
  self.sword_projectile_timer = 12
  self.sword_projectile_delay = 12
  self.entrance_scene = L{0,0}
  self.in_dungeon = false
  self.exit_scene = tuple
  self.active_item = ""
  self.items = L{}
  self.playerFront = BA(L{255,255,255,255,63,15,47,15,191,255,255,255,255,31,31,31,31,31,30,31,30,31,31,31,31,31})
  self.playerLeft = BA(L{255,255,255,255,63,15,47,15,255,255,255,255,255,31,31,31,31,31,30,31,30,31,31,31,31,31})
  self.playerRight = BA(L{255,255,255,255,255,15,47,15,63,255,255,255,255,31,31,31,31,31,30,31,30,31,31,31,31,31})
  self.playerBack = BA(L{255,255,255,255,191,15,15,15,63,255,255,255,255,31,31,31,31,31,30,31,30,31,31,31,31,31})
  self.playerLeftWalk = BA(L{255,255,255,255,63,15,47,15,255,255,255,255,255,31,31,31,31,30,31,31,31,30,31,31,31,31})
  self.playerRightWalk = BA(L{255,255,255,255,255,15,47,15,63,255,255,255,255,31,31,31,31,30,31,31,31,30,31,31,31,31})
  self.playerFrontWalk1 = BA(L{255,255,255,255,63,15,47,15,191,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.playerFrontWalk2 = BA(L{255,255,255,255,63,15,47,15,191,255,255,255,255,31,31,31,31,31,30,31,31,31,31,31,31,31})
  self.playerBackWalk1 = BA(L{255,255,255,255,191,15,15,15,63,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.playerBackWalk2 = BA(L{255,255,255,255,191,15,15,15,63,255,255,255,255,31,31,31,31,31,30,31,31,31,31,31,31,31})
  self.playerLift = BA(L{255,255,255,255,207,15,47,15,207,255,255,255,255,31,31,31,31,31,30,31,30,31,31,31,31,31})
  self.swordRight1 = BA(L{255,255,255,255,191,15,47,15,191,255,255,255,255,31,31,31,31,30,31,31,30,31,31,31,31,31})
  self.swordRight2 = BA(L{255,255,255,255,191,15,47,15,191,31,255,255,255,31,31,31,31,30,31,31,30,31,31,31,31,31})
  self.swordRight3 = BA(L{255,255,255,255,191,15,47,15,191,31,191,191,255,31,31,31,31,30,31,31,30,31,31,31,31,31})
  self.swordRight4 = BA(L{255,255,255,255,191,15,47,15,191,31,191,191,191,31,31,31,31,30,31,31,30,31,31,31,31,31})
  self.swordFront1 = BA(L{255,255,255,255,191,15,47,15,255,255,255,255,255,31,31,31,31,31,31,30,30,31,31,31,31,31})
  self.swordFront2 = BA(L{255,255,255,255,191,15,47,15,255,255,255,255,255,31,31,31,31,31,29,28,28,31,31,31,31,31})
  self.swordFront3 = BA(L{255,255,255,255,191,15,47,15,255,255,255,255,255,31,31,31,31,31,29,16,28,31,31,31,31,31})
  self.swordFront4 = BA(L{255,255,255,255,191,15,47,15,255,255,255,255,255,31,31,31,31,31,29,0,28,31,31,31,31,31})
  self.swordBack1 = BA(L{255,255,255,255,255,15,15,15,191,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.swordBack2 = BA(L{255,255,255,255,255,15,7,15,191,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.swordBack3 = BA(L{255,255,255,255,255,15,1,15,191,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.swordBack4 = BA(L{255,255,255,255,255,7,0,7,191,255,255,255,255,31,31,31,31,31,31,31,30,31,31,31,31,31})
  self.playerSprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.playerFront,self.playerBack),self.playerLeft),self.playerRight),self.playerLeft,nil,1,nil,nil)
  self.playerSprite.x = 29
  self.playerSprite.y = 13
  self.up_walking_sprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.playerBack,self.playerBackWalk1),self.playerBack),self.playerBackWalk2),nil,nil,1,nil,nil)
  self.down_walking_sprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.playerFront,self.playerFrontWalk1),self.playerFront),self.playerFrontWalk2),nil,nil,1,nil,nil)
  self.left_walking_sprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.playerLeft,self.playerLeft),self.playerLeftWalk),self.playerLeftWalk),nil,nil,1,nil,nil)
  self.right_walking_sprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.playerRight,self.playerRight),self.playerRightWalk),self.playerRightWalk),nil,nil,1,nil,nil)
  self.lifting_sprite = thumby.Sprite(13,13,self.playerLift,nil,nil,1,nil,nil)
  self.moveNum = 1
  self.walkCounter = 0
  self.swordCounter = 0
  self.swinging = false
 end
 Player.death = function(self,display)
  if (self.hearts < 1) then
   display:fill(0)
   display:drawText("GAME OVER",10,17,1)
   display:update()
   sleep(2)
   thumby.thumbyHardware:reset()
  end
 end
 Player.get_collision = function(self,collider,mod1,mod2,mod3,mod4,mod5,mod6)
  if (((ADD(self.playerSprite.x,mod1) < ADD(collider.x,mod2)) and (ADD(self.playerSprite.x,mod3) > collider.x)) and ((collider.y < ADD(self.playerSprite.y,mod4)) and (ADD(collider.y,mod5) > ADD(self.playerSprite.y,mod6)))) then
   self.isColliding = true
   self.colliding_wall = collider
  end
 end
 Player.process_hit = function(self,direction,enemy,thumby)
  if (enemy.enemy_type == "leever") then
   if not TRUE(enemy.is_buried) then
    thumby.audio:playBlocking(392,50)
    thumby.audio:play(523,150)
    enemy.health = (enemy.health - 1)
    if (enemy.facingDirection == "up") then
     if (direction == "down") then
      enemy.y = (enemy.y + 4)
     end
    elseif (enemy.facingDirection == "down") then
     if (direction == "up") then
      enemy.y = (enemy.y - 4)
     end
    elseif (enemy.facingDirection == "left") then
     if (direction == "right") then
      enemy.x = (enemy.x + 4)
     end
    elseif (enemy.facingDirection == "right") then
     if (direction == "left") then
      enemy.x = (enemy.x - 4)
     end
    end
   end
  end
  if (enemy.enemy_type == "stalfos") then
   thumby.audio:playBlocking(392,50)
   thumby.audio:play(523,150)
   enemy.health = (enemy.health - 1)
   if (enemy.facingDirection == "up") then
    if (direction == "down") then
     enemy.y = (enemy.y + 4)
    end
   elseif (enemy.facingDirection == "down") then
    if (direction == "up") then
     enemy.y = (enemy.y - 4)
    end
   elseif (enemy.facingDirection == "left") then
    if (direction == "right") then
     enemy.x = (enemy.x + 4)
    end
   elseif (enemy.facingDirection == "right") then
    if (direction == "left") then
     enemy.x = (enemy.x - 4)
    end
   end
  elseif not (enemy.enemy_type == "blade") then
   thumby.audio:playBlocking(392,50)
   thumby.audio:play(523,150)
   enemy.health = (enemy.health - 1)
  end
 end
 Player.hit_detection = function(self,enemy_controller,thumby)
  local enemy, enemy_index
  for enemy in ITER(enemy_controller.enemies) do
   if (self.facingDirection == "up") then
    if ((((self.playerSprite.x + 6) <= (enemy.x + 5)) and ((self.playerSprite.x + 7) >= enemy.x)) and ((enemy.y < (self.playerSprite.y + 4)) and ((enemy.y + 5) > self.playerSprite.y))) then
     if TRUE(self.swinging) then
      self:process_hit(self.facingDirection,enemy,thumby)
     end
    end
   elseif (self.facingDirection == "down") then
    if ((((self.playerSprite.x + 6) <= (enemy.x + 5)) and ((self.playerSprite.x + 7) >= enemy.x)) and ((enemy.y < (self.playerSprite.y + 13)) and ((enemy.y + 5) > (self.playerSprite.y + 9)))) then
     if TRUE(self.swinging) then
      self:process_hit(self.facingDirection,enemy,thumby)
     end
    end
   elseif (self.facingDirection == "right") then
    if ((((self.playerSprite.x + 6) < (enemy.x + 5)) and ((self.playerSprite.x + 13) > enemy.x)) and ((enemy.y <= (self.playerSprite.y + 7)) and ((enemy.y + 5) >= (self.playerSprite.y + 6)))) then
     if TRUE(self.swinging) then
      self:process_hit(self.facingDirection,enemy,thumby)
     end
    end
   elseif (self.facingDirection == "left") then
    if (((self.playerSprite.x < (enemy.x + 5)) and ((self.playerSprite.x + 4) > enemy.x)) and ((enemy.y <= (self.playerSprite.y + 7)) and ((enemy.y + 5) >= (self.playerSprite.y + 6)))) then
     if TRUE(self.swinging) then
      self:process_hit(self.facingDirection,enemy,thumby)
     end
    end
   end
   if not (enemy.enemy_type == "blade") then
    if (enemy.health < 1) then
     enemy.is_dead = true
     enemy_controller.enemies_used = ADD(enemy_controller.enemies_used,L{enemy.identity})
     self.loot_randomizer = randrange(0,5)
     if (self.loot_randomizer == 1) then
      self.type_of_loot = IDX(self.loot_types,0)
     elseif (self.loot_randomizer == 2) then
      self.type_of_loot = IDX(self.loot_types,1)
     elseif (self.loot_randomizer == 3) then
      self.type_of_loot = IDX(self.loot_types,2)
     elseif (self.loot_randomizer == 4) then
      self.type_of_loot = IDX(self.loot_types,3)
     else
      self.type_of_loot = IDX(self.loot_types,4)
     end
     enemy_controller.loot:append(Loot(enemy.x,enemy.y,self.type_of_loot,thumby))
     while (enemy_controller.animation_counter < enemy_controller.animation_length) do
      enemy.map_to_display = L{enemy.blank_map,0,0}
      enemy_controller:display_death_sprite(enemy)
     end
     enemy.health = enemy.starting_health
     enemy.is_dead = false
     enemy_index = enemy_controller.enemies:index(enemy)
     DEL(enemy_controller.enemies,enemy_index)
     enemy_controller.animation_counter = 0
    end
    if (LEN(enemy_controller.enemies) == 0) then
     enemy_controller.enemies_killed = true
    end
   end
  end
 end
 Player.save_game = function(self,scene_controller,json)
  local save_list, savefile
  save_list = L{6,self.max_hearts,self.rupees,self.keys,self.bombs,scene_controller.isDangerous,scene_controller.doors_unlocked,scene_controller.keys_used}
  do
   local savefile = OPEN("/Games/Thelda/save.json","w")
   json:dump(save_list,savefile)
  end
 end
 Player.remove_block_lock = function(self,scene_controller)
  local blocklock
  if (HAS(scene_controller.this_scene,"blocklocks")) then
   for blocklock in ITER(scene_controller.block_locks) do
    if EQ(blocklock.id,self.colliding_wall.id) then
     scene_controller.doors_unlocked:append(blocklock.id)
     scene_controller.block_locks:remove(blocklock)
    end
   end
  end
 end
 Player.move_player = function(self,scene_controller,enemy_controller,thumby,json)
  local item, lock, key, door, enemy, rock, rock_index, magic, magic_index, collidables, collidable, player_sprite_x, player_sprite_y
  for item in ITER(scene_controller.items) do
   if ((((self.playerSprite.x + 4) < (item.x + 5)) and ((self.playerSprite.x + 9) > item.x)) and ((item.y < (self.playerSprite.y + 9)) and ((item.y + 5) > (self.playerSprite.y + 4)))) then
    if TRUE(scene_controller.isDangerous) then
     if TRUE(item.sword) then
      scene_controller.isDangerous = false
      IDX(IDX(scene_controller.this_scene,"items"),0).y = (IDX(IDX(scene_controller.this_scene,"items"),0).y - 40)
     end
    elseif (item.item_type == "heartcontainer") then
     self.max_hearts = (self.max_hearts + 2)
     self.hearts = self.max_hearts
     scene_controller.heart_containers_used:append(item.identity)
     scene_controller.items:remove(item)
    end
   end
  end
  for lock in ITER(scene_controller.locks) do
   if ((((self.playerSprite.x + 4) < (lock.x + 6)) and ((self.playerSprite.x + 9) > (lock.x - 1))) and (((lock.y - 1) < (self.playerSprite.y + 9)) and ((lock.y + 6) > (self.playerSprite.y + 4)))) then
    if (self.keys > 0) then
     scene_controller.doors_unlocked:append(lock.identity)
     scene_controller.locks:remove(lock)
     NOOP(scene_controller.doors_unlocked)
     self.keys = (self.keys - 1)
     self.keys_text = STR(self.keys)
    end
   end
  end
  for key in ITER(scene_controller.keys) do
   if (not TRUE(key.carried) and EQ(key.home_scene,scene_controller.scene_string)) then
    if ((((self.playerSprite.x + 4) < (key.x + 3)) and ((self.playerSprite.x + 9) > key.x)) and ((key.y < (self.playerSprite.y + 9)) and ((key.y + 3) > (self.playerSprite.y + 4)))) then
     if not TRUE(key.conditional) then
      NOOP(("keys used: " .. STR(scene_controller.keys_used)))
      NOOP(("key id: " .. STR(key.identity)))
      if not (HAS(scene_controller.keys_used,key.identity)) then
       scene_controller.keys_used:append(key.identity)
       scene_controller.keys:remove(key)
       scene_controller.key_assigned = false
       NOOP(scene_controller.keys_used)
       self.keys = (self.keys + 1)
       self.keys_text = STR(self.keys)
      end
     elseif EQ(enemy_controller.enemies,L{}) then
      NOOP(("keys used: " .. STR(scene_controller.keys_used)))
      NOOP(("key id: " .. STR(key.identity)))
      if not (HAS(scene_controller.keys_used,key.identity)) then
       scene_controller.keys_used:append(key.identity)
       scene_controller.keys:remove(key)
       scene_controller.key_assigned = false
       NOOP(scene_controller.keys_used)
       self.keys = (self.keys + 1)
       self.keys_text = STR(self.keys)
      end
     end
    end
   end
  end
  for door in ITER(scene_controller.doors) do
   if (EQ(self.playerSprite.x,(door.x - 4)) and EQ(self.playerSprite.y,(door.y - 4))) then
    self:save_game(scene_controller,json)
    scene_controller:clear_scene(enemy_controller)
    self.entranceCoords = L{self.playerSprite.x,(self.playerSprite.y + 5)}
    if TRUE(scene_controller.is_dungeon) then
     self.entrance_scene = L{scene_controller.scene_x,scene_controller.scene_y}
     NOOP(("Entrance Scene: " .. STR(self.entrance_scene)))
     scene_controller.scene_x = (scene_controller.scene_x * (-100))
     scene_controller.scene_y = (scene_controller.scene_y * 100)
     self.exit_scene = L{scene_controller.scene_x,scene_controller.scene_y}
     NOOP(("Exit Scene: " .. STR(self.exit_scene)))
     self.in_dungeon = true
     scene_controller.in_dungeon = true
     self.playerSprite.x = 29
     self.playerSprite.y = 31
     scene_controller.is_dungeon = false
    else
     scene_controller.scene_x = (scene_controller.scene_x * (-1))
     scene_controller.scene_y = (scene_controller.scene_y + 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.x = 29
     self.playerSprite.y = 31
     self.inCave = true
    end
    do return  end
   end
  end
  for enemy in ITER(enemy_controller.enemies) do
   if not TRUE(enemy.prespawn) then
    if ((((self.playerSprite.x + 4) < (enemy.x + 5)) and ((self.playerSprite.x + 9) > enemy.x)) and ((enemy.y < (self.playerSprite.y + 9)) and ((enemy.y + 5) > (self.playerSprite.y + 4)))) then
     if not TRUE(self.enemyCollision) then
      if (self.enemyCollisionBuffer >= 20) then
       if (enemy.enemy_type == "leever") then
        if not TRUE(enemy.is_buried) then
         thumby.audio:playBlocking(523,50)
         thumby.audio:play(392,200)
         self.hearts = (self.hearts - enemy.damage)
         thumby.display:fill(1)
         if (enemy.facingDirection == "up") then
          enemy.facingDirection = "down"
         elseif (enemy.facingDirection == "down") then
          enemy.facingDirection = "up"
         elseif (enemy.facingDirection == "left") then
          enemy.facingDirection = "right"
         elseif (enemy.facingDirection == "right") then
          enemy.facingDirection = "left"
         end
        end
       else
        thumby.audio:playBlocking(523,50)
        thumby.audio:play(392,200)
        self.hearts = (self.hearts - enemy.damage)
        thumby.display:fill(1)
       end
       self.enemyCollisionBuffer = 0
      end
     end
    end
   end
   if (enemy.enemy_type == "octorok") then
    for rock in ITER(enemy.rocks) do
     if ((((self.playerSprite.x + 4) < (rock.x + 3)) and ((self.playerSprite.x + 9) > rock.x)) and ((rock.y < (self.playerSprite.y + 9)) and ((rock.y + 3) > (self.playerSprite.y + 4)))) then
      if ((self.facingDirection == "up") and (rock.direction == "down")) then
       rock.direction = "up"
       rock.reflected = true
       thumby.audio:play(4186,50)
      elseif ((self.facingDirection == "down") and (rock.direction == "up")) then
       rock.direction = "down"
       rock.reflected = true
       thumby.audio:play(4186,50)
      elseif ((self.facingDirection == "right") and (rock.direction == "left")) then
       rock.direction = "right"
       rock.reflected = true
       thumby.audio:play(4186,50)
      elseif ((self.facingDirection == "left") and (rock.direction == "right")) then
       rock.direction = "left"
       rock.reflected = true
       thumby.audio:play(4186,50)
      else
       thumby.audio:playBlocking(523,50)
       thumby.audio:play(392,200)
       self.hearts = (self.hearts - 1)
       thumby.display:fill(1)
       rock_index = enemy.rocks:index(rock)
       DEL(enemy.rocks,rock_index)
      end
     end
    end
   end
   if ((enemy.enemy_type == "zora") or (enemy.enemy_type == "aquamentus")) then
    for magic in ITER(enemy.magic) do
     if ((((self.playerSprite.x + 4) < (magic.x + 3)) and ((self.playerSprite.x + 9) > magic.x)) and ((magic.y < (self.playerSprite.y + 9)) and ((magic.y + 3) > (self.playerSprite.y + 4)))) then
      NOOP("hit by magic")
      thumby.audio:playBlocking(523,50)
      thumby.audio:play(392,200)
      self.hearts = (self.hearts - 1)
      thumby.display:fill(1)
      magic_index = enemy.magic:index(magic)
      DEL(enemy.magic,magic_index)
      enemy.has_fired = true
     end
    end
   end
  end
  self.enemyCollisionBuffer = (self.enemyCollisionBuffer + 1)
  if (self.enemyCollisionBuffer > 20) then
   self.enemyCollision = false
  end
  collidables = ADD(ADD(ADD(ADD(ADD(ADD(ADD(scene_controller.walls,scene_controller.bushes),scene_controller.water),scene_controller.barriers),scene_controller.locks),scene_controller.blocks),scene_controller.pushable_blocks),scene_controller.block_locks)
  if TRUE(thumby.buttonU:pressed()) then
   if not TRUE(self.isTransitioning) then
    self.isColliding = false
    self.facingDirection = "up"
    for collidable in ITER(collidables) do
     self:get_collision(collidable,4,5,9,9,5,3)
    end
    if TRUE(self.isColliding) then
     if (HAS(scene_controller.pushable_blocks,self.colliding_wall)) then
      if EQ(self.colliding_wall.pushable,self.facingDirection) then
       self.colliding_wall.y = (self.colliding_wall.y - 5)
       self.colliding_wall.pushable = "Null"
       self:remove_block_lock(scene_controller)
      end
     end
     self.playerSprite.y = (self.colliding_wall.y + 2)
     self.isColliding = false
    end
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = self.up_walking_sprite
    self.playerSprite.x = player_sprite_x
    self.playerSprite.y = player_sprite_y
    self.playerSprite:setFrame(self.walkCounter)
    if (self.playerSprite.y > 1) then
     if not TRUE(self.isColliding) then
      self.playerSprite.y = (self.playerSprite.y - self.moveNum)
     end
    else
     scene_controller.is_dungeon = false
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     scene_controller.scene_y = (scene_controller.scene_y + 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.y = (self.playerSprite.y + 30)
     self.isTransitioning = true
    end
   end
  end
  if TRUE(thumby.buttonD:pressed()) then
   if not TRUE(self.isTransitioning) then
    self.isColliding = false
    self.facingDirection = "down"
    for collidable in ITER(collidables) do
     self:get_collision(collidable,4,5,9,10,5,4)
    end
    if TRUE(self.isColliding) then
     if (HAS(scene_controller.pushable_blocks,self.colliding_wall)) then
      if EQ(self.colliding_wall.pushable,self.facingDirection) then
       self.colliding_wall.y = (self.colliding_wall.y + 5)
       self.colliding_wall.pushable = "Null"
       self:remove_block_lock(scene_controller)
      end
     end
     self.playerSprite.y = (self.colliding_wall.y - 10)
     self.isColliding = false
    end
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = self.down_walking_sprite
    self.playerSprite.x = player_sprite_x
    self.playerSprite.y = player_sprite_y
    self.playerSprite:setFrame(self.walkCounter)
    if (self.playerSprite.y < 31) then
     if not TRUE(self.isColliding) then
      self.playerSprite.y = ADD(self.playerSprite.y,self.moveNum)
     end
    elseif TRUE(self.inCave) then
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     scene_controller.scene_x = (scene_controller.scene_x * (-1))
     scene_controller.scene_y = (scene_controller.scene_y - 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.x = IDX(self.entranceCoords,0)
     self.playerSprite.y = IDX(self.entranceCoords,1)
     self.inCave = false
     scene_controller.is_still_here = false
    elseif TRUE(self.in_dungeon) then
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     if (EQ(scene_controller.scene_x,IDX(self.exit_scene,0)) and EQ(scene_controller.scene_y,IDX(self.exit_scene,1))) then
      scene_controller.scene_x = IDX(self.entrance_scene,0)
      scene_controller.scene_y = IDX(self.entrance_scene,1)
      self.playerSprite.x = IDX(self.entranceCoords,0)
      self.playerSprite.y = IDX(self.entranceCoords,1)
      NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
      self.in_dungeon = false
      scene_controller.in_dungeon = false
      enemy_controller.enemies_used = L{}
     else
      self:save_game(scene_controller,json)
      self.items = L{}
      scene_controller:clear_scene(enemy_controller)
      scene_controller.scene_y = (scene_controller.scene_y - 1)
      NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
      self.playerSprite.y = (self.playerSprite.y - 30)
      self.isTransitioning = true
     end
    else
     scene_controller.is_dungeon = false
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     scene_controller.scene_y = (scene_controller.scene_y - 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.y = (self.playerSprite.y - 30)
     self.isTransitioning = true
    end
   end
  end
  if TRUE(thumby.buttonL:pressed()) then
   if not TRUE(self.isTransitioning) then
    self.isColliding = false
    self.facingDirection = "left"
    for collidable in ITER(collidables) do
     self:get_collision(collidable,3,5,9,9,5,4)
    end
    if TRUE(self.isColliding) then
     if (HAS(scene_controller.pushable_blocks,self.colliding_wall)) then
      if EQ(self.colliding_wall.pushable,self.facingDirection) then
       self.colliding_wall.x = (self.colliding_wall.x - 5)
       self.colliding_wall.pushable = "Null"
       self:remove_block_lock(scene_controller)
      end
     end
     self.playerSprite.x = (self.colliding_wall.x + 2)
     self.isColliding = false
    end
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = self.left_walking_sprite
    self.playerSprite.x = player_sprite_x
    self.playerSprite.y = player_sprite_y
    self.playerSprite:setFrame(self.walkCounter)
    if (self.playerSprite.x > (-4)) then
     if not TRUE(self.isColliding) then
      self.playerSprite.x = (self.playerSprite.x - self.moveNum)
     end
    else
     scene_controller.is_dungeon = false
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     scene_controller.scene_x = (scene_controller.scene_x - 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.x = (self.playerSprite.x + 67)
     self.isTransitioning = true
    end
   end
  end
  if TRUE(thumby.buttonR:pressed()) then
   if not TRUE(self.isTransitioning) then
    self.isColliding = false
    self.facingDirection = "right"
    for collidable in ITER(collidables) do
     self:get_collision(collidable,4,5,10,9,5,4)
    end
    if TRUE(self.isColliding) then
     if (HAS(scene_controller.pushable_blocks,self.colliding_wall)) then
      if EQ(self.colliding_wall.pushable,self.facingDirection) then
       self.colliding_wall.x = (self.colliding_wall.x + 5)
       self.colliding_wall.pushable = "Null"
       self:remove_block_lock(scene_controller)
      end
     end
     self.playerSprite.x = (self.colliding_wall.x - 10)
     self.isColliding = false
    end
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = self.right_walking_sprite
    self.playerSprite.x = player_sprite_x
    self.playerSprite.y = player_sprite_y
    self.playerSprite:setFrame(self.walkCounter)
    if (self.playerSprite.x < 63) then
     if not TRUE(self.isColliding) then
      self.playerSprite.x = ADD(self.playerSprite.x,self.moveNum)
     end
    else
     scene_controller.is_dungeon = false
     self:save_game(scene_controller,json)
     self.items = L{}
     scene_controller:clear_scene(enemy_controller)
     scene_controller.scene_x = (scene_controller.scene_x + 1)
     NOOP(("Scene:" .. STR(scene_controller.scene_x) .. ", " .. STR(scene_controller.scene_y)))
     self.playerSprite.x = (self.playerSprite.x - 67)
     self.isTransitioning = true
    end
   end
  end
  if not TRUE(thumby:dpadPressed()) then
   self.walkCounter = 0
   self.playerSprite:setFrame(self.walkCounter)
  end
  self.walkCounter = (self.walkCounter + 1)
  thumby.display:drawSprite(self.playerSprite)
  self.isTransitioning = false
 end
 Player.swing_sword = function(self,enemy_controller,thumby)
  local projectile, player_sprite_x, player_sprite_y
  if (LEN(self.sword_projectile) >= 1) then
   for projectile in ITER(self.sword_projectile) do
    if (projectile.timer > projectile.lifespan) then
     projectile.dying = true
    end
    if ((projectile.x < 0) or ((projectile.x + 2) >= 71) or (projectile.y <= 4) or ((projectile.y + 2) >= 39)) then
     projectile.dying = true
    end
    if (projectile.dying == true) then
     projectile:display_death_sprite(thumby)
     if (projectile.animation_counter > 3) then
      self.sword_projectile = L{}
     end
    else
     projectile:move(enemy_controller,thumby)
    end
   end
  else
   self.sword_projectile_timer = (self.sword_projectile_timer + 1)
  end
  if ((self.facingDirection == "up") and not TRUE(thumby:actionPressed())) then
   self.playerSprite = self.up_walking_sprite
   self.swing_counter = 0
  elseif ((self.facingDirection == "down") and not TRUE(thumby:actionPressed())) then
   self.playerSprite = self.down_walking_sprite
   self.swing_counter = 0
  elseif ((self.facingDirection == "right") and not TRUE(thumby:actionPressed())) then
   self.playerSprite = self.right_walking_sprite
   self.swing_counter = 0
  elseif ((self.facingDirection == "left") and not TRUE(thumby:actionPressed())) then
   self.playerSprite = self.left_walking_sprite
   self.swing_counter = 0
  end
  thumby.display:drawSprite(self.playerSprite)
  if (TRUE(thumby.buttonA:pressed()) and (self.swing_counter < 5)) then
   if (EQ(self.hearts,self.max_hearts) and EQ(self.sword_projectile,L{})) then
    if (self.sword_projectile_timer > self.sword_projectile_delay) then
     self.sword_projectile:append(Sword(self.facingDirection,(self.playerSprite.x + 4),(self.playerSprite.y + 4),enemy_controller,thumby))
     self.sword_projectile_timer = 0
    end
   end
   self.swinging = true
   self.swordCounter = 0
   while ((self.facingDirection == "right") and (self.swordCounter <= 4)) do
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.swordRight1,self.swordRight2),self.swordRight3),self.swordRight4),player_sprite_x,player_sprite_y,1,nil,nil)
    self.playerSprite:setFrame(self.swordCounter)
    thumby.display:drawSprite(self.playerSprite)
    self.swordCounter = (self.swordCounter + 1)
   end
   while ((self.facingDirection == "left") and (self.swordCounter <= 4)) do
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.swordRight1,self.swordRight2),self.swordRight3),self.swordRight4),player_sprite_x,player_sprite_y,1,1,nil)
    self.playerSprite:setFrame(self.swordCounter)
    thumby.display:drawSprite(self.playerSprite)
    self.swordCounter = (self.swordCounter + 1)
   end
   while ((self.facingDirection == "up") and (self.swordCounter <= 4)) do
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.swordBack1,self.swordBack2),self.swordBack3),self.swordBack4),player_sprite_x,player_sprite_y,1,nil,nil)
    self.playerSprite:setFrame(self.swordCounter)
    thumby.display:drawSprite(self.playerSprite)
    self.swordCounter = (self.swordCounter + 1)
   end
   while ((self.facingDirection == "down") and (self.swordCounter <= 4)) do
    player_sprite_x = self.playerSprite.x
    player_sprite_y = self.playerSprite.y
    self.playerSprite = thumby.Sprite(13,13,ADD(ADD(ADD(self.swordFront1,self.swordFront2),self.swordFront3),self.swordFront4),player_sprite_x,player_sprite_y,1,nil,nil)
    self.playerSprite:setFrame(self.swordCounter)
    thumby.display:drawSprite(self.playerSprite)
    self.swordCounter = (self.swordCounter + 1)
   end
   self.swing_counter = (self.swing_counter + 1)
  else
   self.swinging = false
  end
  thumby.display:drawSprite(self.playerSprite)
 end
 Player.use_item = function(self,enemy_controller,thumby)
  local bomb_x, bomb_y, item, enemy
  if TRUE(thumby.buttonB:pressed()) then
   if (self.active_item == "boomerang") then
    if EQ(self.items,L{}) then
     self.items:append(Boomerang(self.playerSprite,self.facingDirection,thumby.display))
    end
   elseif ((self.active_item == "bombs") and (self.bombs >= 1)) then
    if EQ(self.items,L{}) then
     if (self.facingDirection == "up") then
      bomb_x = (self.playerSprite.x + 4)
      bomb_y = (self.playerSprite.y - 1)
     elseif (self.facingDirection == "down") then
      bomb_x = (self.playerSprite.x + 4)
      bomb_y = (self.playerSprite.y + 9)
     elseif (self.facingDirection == "right") then
      bomb_x = (self.playerSprite.x + 9)
      bomb_y = (self.playerSprite.y + 4)
     elseif (self.facingDirection == "left") then
      bomb_x = self.playerSprite.x
      bomb_y = (self.playerSprite.y + 4)
     else
      bomb_x = playerSprite.x
      bomb_y = playerSprite.y
     end
     self.items:append(Bomb(bomb_x,bomb_y))
     if (self.bombs > 0) then
      self.bombs = (self.bombs - 1)
     end
    end
   end
  end
  if not EQ(self.items,L{}) then
   for item in ITER(self.items) do
    if (item.item_type == "boomerang") then
     item:move(thumby.display,self.playerSprite,self.items)
     for enemy in ITER(enemy_controller.enemies) do
      if ((enemy.x < (item.x + 5)) and ((enemy.x + 5) > item.x) and (item.y < (enemy.y + 5)) and ((item.y + 5) > enemy.y)) then
       thumby.audio:play(4186,50)
       item.lifecounter = item.lifespan
       if not TRUE(enemy.frozen) then
        if (not (enemy.enemy_type == "blade") and not (enemy.enemy_type == "aquamentus")) then
         enemy.frozen = true
        end
       end
      end
     end
     if (((((self.playerSprite.x + 4) < (item.x + 5)) and ((self.playerSprite.x + 9) > item.x)) and ((item.y < (self.playerSprite.y + 9)) and ((item.y + 5) > (self.playerSprite.y + 4)))) and (item.lifecounter >= item.lifespan)) then
      self.items:remove(item)
     else
      item.lifecounter = (item.lifecounter + 1)
     end
    elseif (item.item_type == "bomb") then
     if (item.timer >= 40) then
      item:explode(thumby.display)
      thumby.audio:play(523,150)
      for enemy in ITER(enemy_controller.enemies) do
       if ((enemy.x < (item.x + 10)) and ((enemy.x + 5) > (item.x - 5)) and (enemy.y < (item.y + 10)) and ((enemy.y + 5) > (item.y - 5))) then
        enemy.health = (enemy.health - 3)
       end
      end
      if (item.timer == 42) then
       if (((self.playerSprite.x - 4) < (item.x + 10)) and ((self.playerSprite.x + 9) > (item.x - 5)) and ((self.playerSprite.y - 4) < (item.y + 10)) and ((self.playerSprite.y + 9) > (item.y - 5))) then
        thumby.audio:playBlocking(523,50)
        thumby.audio:play(392,200)
        self.hearts = (self.hearts - 2)
        thumby.display:fill(1)
       end
      end
      if (item.timer >= 43) then
       self.items:remove(item)
      end
     else
      thumby.display:blit(BA(L{31,3,9,2,31}),item.x,item.y,5,5,1,0,0)
      item.timer = (item.timer + 1)
     end
    end
   end
  end
 end
 return {randrange=randrange, sleep=sleep, path=path, Sword=Sword, Boomerang=Boomerang, Bomb=Bomb, Loot=Loot, Player=Player}
end
MODULES["scenecontroller"] = function()
 local gc, path, T, Door, Block, Pushable_Block, Block_Lock, Key, SceneController
 gc = IMPORT("gc")
 path = IMPORT("sys").path
 path:append("/Games/Thelda")
 T = CLASS()
 T.__init__ = function(self,x,y)
  self.x = x
  self.y = y
 end
 Door = CLASS()
 Door.__init__ = function(self,x,y)
  self.x = x
  self.y = y
  self.cave_door = BA(L{0,0,0,0,0})
 end
 Block = CLASS()
 Block.__init__ = function(self,x,y)
  self.x = x
  self.y = y
 end
 Pushable_Block = CLASS()
 Pushable_Block.__init__ = function(self,x,y,push_direction,identity)
  self.pushable = push_direction
  self.id = identity
  self.x = x
  self.y = y
 end
 Block_Lock = CLASS()
 Block_Lock.__init__ = function(self,x,y,identity,direction)
  self.x = x
  self.y = y
  self.id = identity
  self.direction = direction
 end
 Key = CLASS()
 Key.__init__ = function(self,x,y,is_solo,identity,scenestring,conditional)
  self.key = BA(L{31,13,2,29,31})
  self.identity = identity
  self.x = x
  self.y = y
  self.solo = is_solo
  self.carried = false
  self.home_scene = scenestring
  self.conditional = conditional
 end
 SceneController = CLASS()
 SceneController.__init__ = function(self)
  self.scene_x = 8
  self.scene_y = 0
  self.wall = BA(L{8,22,5,26,4})
  self.water_tile = BA(L{7,26,31,11,28})
  self.bush = BA(L{17,14,14,4,1})
  self.bridge_tile = BA(L{65,93,65,93,65})
  self.tree_tile = BA(L{30,29,0,0,23})
  self.sand_tile = BA(L{0})
  self.walls = L{}
  self.water = L{}
  self.bushes = L{}
  self.doors = L{}
  self.sprites = L{}
  self.items = L{}
  self.slopes = L{}
  self.bridges = L{}
  self.sand = L{}
  self.trees = L{}
  self.barriers = L{}
  self.doorways = L{}
  self.stairs = L{}
  self.locks = L{}
  self.keys = L{}
  self.blocks = L{}
  self.pushable_blocks = L{}
  self.block_locks = L{}
  self.frame_timer = 0
  self.frame_delay = 0
  self.is_still_here = false
  self.is_dungeon = false
  self.in_dungeon = false
  self.built = false
  self.isDangerous = true
  self.doors_unlocked = L{}
  self.keys_used = L{}
  self.heart_containers_used = L{}
  self.key_assigned = false
  NOOP(("Items:" .. STR(LEN(self.items))))
 end
 SceneController.build_scene = function(self,x,y,font_handler,display,enemy_controller)
  local scene_modules, abs_x, module_name, module, scenes_class, Scenes80, wall, barrier, water, bridge, sand, door, stairs, bush, sprite, item, tree, doorway, lock, key, block, pushableblock, blocklock, slope
  self.dungeon_wall = BA(L{0,252,250,246,14,238,238,236,226,238,238,238,238,236,226,238,238,238,238,236,226,238,238,238,238,236,226,238,238,238,236,226,238,238,238,0,222,189,189,0,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,255,0,3,3,3,0,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3,3})
  if not TRUE(self.built) then
   self.scene_string = ("scene " .. STR(x) .. "," .. STR(y))
   scene_modules = D{[1]="scenes1",[2]="scenes2",[3]="scenes3",[4]="scenes4",[5]="scenes5",[6]="scenes6",[7]="scenes7",[8]="scenes8",[9]="scenes9",[10]="scenes10",[11]="scenes11",[12]="scenes12",[13]="scenes13"}
   abs_x = math.abs(x)
   if (HAS(scene_modules,abs_x)) then
    module_name = IDX(scene_modules,abs_x)
    module = IMPORT(module_name)
    scenes_class = GETATTR(module,("Scenes" .. STR(abs_x)))
    self.this_scene = IDX(scenes_class().scenes,self.scene_string)
   elseif (x < (-20)) then
    Scenes80 = IMPORT("dungeons1").Scenes80
    self.this_scene = IDX(Scenes80().scenes,self.scene_string)
   end
   if (HAS(self.this_scene,"dungeon")) then
    self.is_dungeon = true
   end
   if EQ(self.walls,L{}) then
    if (HAS(self.this_scene,"walls")) then
     for wall in ITER(IDX(self.this_scene,"walls")) do
      self.walls:append(T(IDX(wall,0),IDX(wall,1)))
     end
     if (LEN(self.walls) > 0) then
      NOOP(("Walls:" .. STR(LEN(self.walls))))
     end
    end
   end
   if EQ(self.barriers,L{}) then
    if (HAS(self.this_scene,"barriers")) then
     for barrier in ITER(IDX(self.this_scene,"barriers")) do
      self.barriers:append(T(IDX(barrier,0),IDX(barrier,1)))
     end
     if (LEN(self.barriers) > 0) then
      NOOP(("Barriers:" .. STR(LEN(self.barriers))))
     end
    end
   end
   if EQ(self.water,L{}) then
    if (HAS(self.this_scene,"water")) then
     for water in ITER(IDX(self.this_scene,"water")) do
      self.water:append(T(IDX(water,0),IDX(water,1)))
     end
     if (LEN(self.water) > 0) then
      NOOP(("Water:" .. STR(LEN(self.water))))
     end
    end
   end
   if EQ(self.bridges,L{}) then
    if (HAS(self.this_scene,"bridges")) then
     for bridge in ITER(IDX(self.this_scene,"bridges")) do
      self.bridges:append(T(IDX(bridge,0),IDX(bridge,1)))
     end
     if (LEN(self.bridges) > 0) then
      NOOP(("Bridges:" .. STR(LEN(self.bridges))))
     end
    end
   end
   if EQ(self.sand,L{}) then
    if (HAS(self.this_scene,"sand")) then
     for sand in ITER(IDX(self.this_scene,"sand")) do
      self.sand:append(T(IDX(sand,0),IDX(sand,1)))
     end
     if (LEN(self.sand) > 0) then
      NOOP(("Sand:" .. STR(LEN(self.sand))))
     end
    end
   end
   if EQ(self.doors,L{}) then
    if (HAS(self.this_scene,"doors")) then
     for door in ITER(IDX(self.this_scene,"doors")) do
      self.doors:append(Door(IDX(door,0),IDX(door,1)))
     end
     if (LEN(self.doors) > 0) then
      NOOP(("Doors:" .. STR(LEN(self.doors))))
     end
    end
   end
   if EQ(self.stairs,L{}) then
    if (HAS(self.this_scene,"stairs")) then
     for stairs in ITER(IDX(self.this_scene,"stairs")) do
      self.stairs:append(T(IDX(stairs,0),IDX(stairs,1)))
     end
     if (LEN(self.doors) > 0) then
      NOOP(("Doors:" .. STR(LEN(self.doors))))
     end
    end
   end
   if EQ(self.bushes,L{}) then
    if (HAS(self.this_scene,"bushes")) then
     for bush in ITER(IDX(self.this_scene,"bushes")) do
      self.bushes:append(T(IDX(bush,0),IDX(bush,1)))
     end
     if (LEN(self.bushes) > 0) then
      NOOP(("Bushes:" .. STR(LEN(self.bushes))))
     end
    end
   end
   if EQ(self.sprites,L{}) then
    if (HAS(self.this_scene,"sprites")) then
     for sprite in ITER(IDX(self.this_scene,"sprites")) do
      self.sprites:append(sprite)
     end
     if (LEN(self.sprites) > 0) then
      NOOP(("Sprites:" .. STR(LEN(self.sprites))))
     end
    end
   end
   if EQ(self.items,L{}) then
    if (HAS(self.this_scene,"items")) then
     for item in ITER(IDX(self.this_scene,"items")) do
      if not (item.item_type == "sword") then
       if not (item.item_type == "heartcontainer") then
        self.items:append(item)
       elseif ((item.item_type == "heartcontainer") and not (HAS(self.heart_containers_used,item.identity))) then
        self.items:append(item)
       end
      elseif TRUE(self.isDangerous) then
       self.items:append(item)
      end
     end
     if (LEN(self.items) > 0) then
      NOOP(("Items:" .. STR(LEN(self.items))))
     end
    end
   end
   if EQ(self.trees,L{}) then
    if (HAS(self.this_scene,"trees")) then
     for tree in ITER(IDX(self.this_scene,"trees")) do
      self.trees:append(T(IDX(tree,0),IDX(tree,1)))
     end
     if (LEN(self.trees) > 0) then
      NOOP(("Trees:" .. STR(LEN(self.trees))))
     end
    end
   end
   if EQ(self.doorways,L{}) then
    if (HAS(self.this_scene,"doorways")) then
     for doorway in ITER(IDX(self.this_scene,"doorways")) do
      self.doorways:append(doorway)
     end
    end
   end
   if EQ(self.locks,L{}) then
    if (HAS(self.this_scene,"locks")) then
     for lock in ITER(IDX(self.this_scene,"locks")) do
      if not (HAS(self.doors_unlocked,lock.identity)) then
       self.locks:append(lock)
      end
     end
    end
   end
   if (HAS(self.this_scene,"keys")) then
    for key in ITER(IDX(self.this_scene,"keys")) do
     if not (HAS(self.keys_used,IDX(key,3))) then
      self.keys:append(Key(IDX(key,0),IDX(key,1),IDX(key,2),IDX(key,3),self.scene_string,IDX(key,4)))
     end
    end
   end
   if EQ(self.blocks,L{}) then
    if (HAS(self.this_scene,"blocks")) then
     for block in ITER(IDX(self.this_scene,"blocks")) do
      self.blocks:append(Block(IDX(block,0),IDX(block,1)))
     end
    end
   end
   if EQ(self.pushable_blocks,L{}) then
    if (HAS(self.this_scene,"pushableblocks")) then
     for pushableblock in ITER(IDX(self.this_scene,"pushableblocks")) do
      self.pushable_blocks:append(Pushable_Block(IDX(pushableblock,0),IDX(pushableblock,1),IDX(pushableblock,2),IDX(pushableblock,3)))
     end
    end
   end
   if EQ(self.block_locks,L{}) then
    if (HAS(self.this_scene,"blocklocks")) then
     for blocklock in ITER(IDX(self.this_scene,"blocklocks")) do
      if not (HAS(self.doors_unlocked,IDX(blocklock,2))) then
       self.block_locks:append(Block_Lock(IDX(blocklock,0),IDX(blocklock,1),IDX(blocklock,2),IDX(blocklock,3)))
      end
     end
    end
   end
   gc:collect()
   self.built = true
  end
  if (HAS(self.this_scene,"null")) then
   font_handler:write("under",26,17)
   font_handler:write("construction",11,22)
  end
  display:drawLine(0,0,0,39,0)
  display:drawLine(71,0,71,39,0)
  for wall in ITER(self.walls) do
   display:blit(self.wall,wall.x,wall.y,5,5,(-1),0,0)
  end
  for water in ITER(self.water) do
   display:blit(self.water_tile,water.x,water.y,5,5,(-1),0,0)
  end
  for bridge in ITER(self.bridges) do
   display:blit(self.bridge_tile,bridge.x,(bridge.y - 1),5,7,(-1),0,0)
  end
  for sand in ITER(self.sand) do
   display:blit(self.sand_tile,sand.x,sand.y,1,1,(-1),0,0)
  end
  for slope in ITER(self.slopes) do
   display:blit(slope.slope,slope.x,slope.y,5,5,(-1),0,0)
  end
  for door in ITER(self.doors) do
   display:blit(door.cave_door,door.x,door.y,5,5,(-1),0,0)
  end
  for stairs in ITER(self.stairs) do
   display:blit(BA(L{15,0,14,0,12}),stairs.x,stairs.y,5,5,(-1),0,0)
  end
  for bush in ITER(self.bushes) do
   if not TRUE(self.in_dungeon) then
    display:blit(self.bush,bush.x,bush.y,5,5,(-1),0,0)
   else
    display:blit(BA(L{10,21,10,21,10}),bush.x,bush.y,5,5,(-1),0,0)
   end
  end
  for item in ITER(self.items) do
   display:blit(item.item,item.x,item.y,5,5,(-1),0,0)
  end
  for tree in ITER(self.trees) do
   display:blit(self.tree_tile,tree.x,tree.y,5,5,(-1),0,0)
  end
  for pushableblock in ITER(self.pushable_blocks) do
   display:blit(BA(L{0,14,6,2,0}),pushableblock.x,pushableblock.y,5,5,(-1),0,0)
  end
  for key in ITER(self.keys) do
   if EQ(key.home_scene,self.scene_string) then
    if TRUE(key.solo) then
     if not TRUE(key.conditional) then
      display:blit(key.key,key.x,key.y,5,5,(-1),0,0)
     elseif (EQ(enemy_controller.enemies,L{}) and (not HAS(self.keys_used,key.identity))) then
      display:blit(key.key,key.x,key.y,5,5,(-1),0,0)
     end
    elseif not TRUE(self.key_assigned) then
     if TRUE(enemy_controller.enemies) then
      self.keyholder = IDX(enemy_controller.enemies,0)
      self.key_assigned = true
      key.carried = true
     else
      key.carried = false
      display:blit(key.key,key.x,key.y,5,5,(-1),0,0)
     end
    elseif (HAS(enemy_controller.enemies,self.keyholder)) then
     key.x = self.keyholder.x
     key.y = self.keyholder.y
     display:blit(key.key,self.keyholder.x,self.keyholder.y,5,5,(-1),0,0)
    else
     key.carried = false
     display:blit(key.key,key.x,key.y,5,5,(-1),0,0)
    end
   end
  end
  if TRUE(self.in_dungeon) then
   display:blit(self.dungeon_wall,1,5,35,18,1,0,0)
   display:blit(self.dungeon_wall,36,5,35,18,1,1,0)
   display:blit(self.dungeon_wall,1,22,35,18,1,0,1)
   display:blit(self.dungeon_wall,36,22,35,18,1,1,1)
   for doorway in ITER(self.doorways) do
    display:blit(doorway.doorway,doorway.x,doorway.y,doorway.size_x,5,0,0,0)
   end
   for lock in ITER(self.locks) do
    display:blit(lock.lock,lock.x,lock.y,lock.size_x,5,1,0,0)
   end
   for blocklock in ITER(self.block_locks) do
    if (blocklock.direction == "EW") then
     display:blit(BA(L{0,10,0,10,0}),blocklock.x,blocklock.y,5,5,(-1),0,0)
    else
     display:blit(BA(L{0,10,0,0,10,0}),blocklock.x,blocklock.y,6,5,(-1),0,0)
    end
   end
   for block in ITER(self.blocks) do
    display:blit(BA(L{0,14,6,2,0}),block.x,block.y,5,5,1,0,0)
   end
  end
  for sprite in ITER(self.sprites) do
   if (EQ(self.scene_x,(-7)) and (self.scene_y == 1) and TRUE(is_dangerous)) then
    self.is_still_here = true
   elseif (EQ(self.scene_x,(-7)) and (self.scene_y == 1) and not TRUE(is_dangerous)) then
    IDX(IDX(self.this_scene,"sprites"),0).y = (IDX(IDX(self.this_scene,"sprites"),0).y - 40)
    IDX(IDX(self.this_scene,"sprites"),1).y = (IDX(IDX(self.this_scene,"sprites"),1).y - 40)
   end
   if (self.frame_delay > 10) then
    sprite:setFrame(self.frame_timer)
    display:drawSprite(sprite)
    self.frame_timer = (self.frame_timer + 1)
    self.frame_delay = 0
   else
    self.frame_delay = (self.frame_delay + 1)
    display:drawSprite(sprite)
   end
  end
 end
 SceneController.clear_scene = function(self,enemy_controller)
  local enemy, magic
  self.walls = L{}
  self.water = L{}
  self.bridges = L{}
  self.sand = L{}
  self.bushes = L{}
  self.doors = L{}
  self.stairs = L{}
  self.sprites = L{}
  self.items = L{}
  self.slopes = L{}
  self.barriers = L{}
  self.trees = L{}
  self.doorways = L{}
  self.locks = L{}
  self.blocks = L{}
  self.pushable_blocks = L{}
  self.block_locks = L{}
  self.key_assigned = false
  for enemy in ITER(enemy_controller.enemies) do
   if (enemy.enemy_type == "zora") then
    for magic in ITER(enemy.magic) do
     enemy.magic:remove(magic)
    end
   end
  end
  enemy_controller.enemies = L{}
  enemy_controller.loot = L{}
  enemy_controller.spawn_counter = 0
  enemy_controller.enemies_killed = false
  self.this_scene = nil
  gc:collect()
  self.built = false
 end
 return {gc=gc, path=path, T=T, Door=Door, Block=Block, Pushable_Block=Pushable_Block, Block_Lock=Block_Lock, Key=Key, SceneController=SceneController}
end
MODULES["scenes1"] = function()
 local Scenes1
 Scenes1 = CLASS()
 Scenes1.__init__ = function(self)
  self.scenes = D{["scene 1,0"]=D{["null"]=L{}},["scene 1,1"]=D{["null"]=L{}},["scene 1,2"]=D{["null"]=L{}},["scene 1,3"]=D{["null"]=L{}},["scene 1,4"]=D{["null"]=L{}},["scene 1,5"]=D{["null"]=L{}},["scene 1,6"]=D{["null"]=L{}},["scene 1,7"]=D{["null"]=L{}}}
 end
 return {Scenes1=Scenes1}
end
MODULES["scenes10"] = function()
 local Scenes10
 Scenes10 = CLASS()
 Scenes10.__init__ = function(self)
  self.scenes = D{["scene 10,0"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{6,10},L{11,10},L{16,10},L{51,10},L{56,10},L{61,10},L{66,10},L{11,15},L{16,15},L{36,15},L{56,15},L{61,15},L{66,15},L{16,20},L{31,20},L{41,20},L{36,25},L{56,25},L{61,25},L{66,25},L{16,30},L{51,30},L{56,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["tektite"]=L{"S10E01","S10E02","S10E03","S10E04"}}},["scene 10,1"]=D{["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{1,10},L{21,15},L{11,20},L{21,25},L{1,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["water"]=L{L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{41,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15}},["enemies"]=D{["octorok"]=L{"S10E05","S10E06","S10E07"},["zora"]=L{"S10E08"}}},["scene 10,2"]=D{["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35}},["water"]=L{L{41,25},L{46,25},L{51,25},L{56,25},L{61,25},L{66,25},L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["zora"]=L{"S10E09"}}},["scene 10,3"]=D{["walls"]=L{L{11,20}},["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{21,10},L{26,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{1,20},L{1,25},L{1,30},L{21,30},L{26,30},L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S10E10","S10E11","S10E12","S10E13","S10E14"}}},["scene 10,4"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{61,10},L{66,10},L{1,15},L{66,15},L{1,20},L{66,20},L{1,25},L{66,25},L{1,30},L{6,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["bushes"]=L{L{16,15},L{51,15},L{16,25},L{51,25}},["water"]=L{L{26,15},L{31,15},L{36,15},L{41,15},L{26,20},L{31,20},L{36,20},L{41,20}}},["scene 10,5"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["sand"]=L{L{1,10},L{16,10},L{31,10},L{46,10},L{61,10},L{6,15},L{21,15},L{36,15},L{51,15},L{66,15},L{11,20},L{26,20},L{41,20},L{56,20},L{1,25},L{16,25},L{31,25},L{46,25},L{61,25},L{6,30},L{21,30},L{36,30},L{51,30},L{66,30}}},["scene 10,6"]=D{["null"]=L{}},["scene 10,7"]=D{["null"]=L{}}}
 end
 return {Scenes10=Scenes10}
end
MODULES["scenes11"] = function()
 local Scenes11
 Scenes11 = CLASS()
 Scenes11.__init__ = function(self)
  self.scenes = D{["scene 11,0"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{6,15},L{11,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15},L{1,25},L{6,25},L{11,25},L{46,25},L{51,25},L{56,25},L{61,25},L{66,25},L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}}},["scene 11,1"]=D{["bushes"]=L{L{46,5},L{51,5},L{56,5},L{66,5},L{51,15},L{51,25},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15}}},["scene 11,2"]=D{["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{56,15},L{56,25},L{46,35},L{51,35},L{56,35},L{66,35}},["water"]=L{L{1,25},L{6,25},L{11,25},L{16,25},L{21,25},L{26,25},L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35}}},["scene 11,3"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{61,10},L{66,10},L{1,30},L{6,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["bushes"]=L{L{21,15},L{46,15},L{21,25},L{46,25}},["doors"]=L{L{51,5}}},["scene 11,4"]=D{["null"]=L{}},["scene 11,5"]=D{["null"]=L{}},["scene 11,6"]=D{["null"]=L{}},["scene 11,7"]=D{["null"]=L{}}}
 end
 return {Scenes11=Scenes11}
end
MODULES["scenes12"] = function()
 local Scenes12
 Scenes12 = CLASS()
 Scenes12.__init__ = function(self)
  self.scenes = D{["scene 12,0"]=D{["null"]=L{}},["scene 12,1"]=D{["null"]=L{}},["scene 12,2"]=D{["null"]=L{}},["scene 12,3"]=D{["null"]=L{}},["scene 12,4"]=D{["null"]=L{}},["scene 12,5"]=D{["null"]=L{}},["scene 12,6"]=D{["null"]=L{}},["scene 12,7"]=D{["null"]=L{}}}
 end
 return {Scenes12=Scenes12}
end
MODULES["scenes13"] = function()
 local Scenes13
 Scenes13 = CLASS()
 Scenes13.__init__ = function(self)
  self.scenes = D{["scene 13,0"]=D{["null"]=L{}},["scene 13,1"]=D{["null"]=L{}},["scene 13,2"]=D{["null"]=L{}},["scene 13,3"]=D{["null"]=L{}},["scene 13,4"]=D{["null"]=L{}},["scene 13,5"]=D{["null"]=L{}},["scene 13,6"]=D{["null"]=L{}},["scene 13,7"]=D{["null"]=L{}}}
 end
 return {Scenes13=Scenes13}
end
MODULES["scenes2"] = function()
 local Scenes2
 Scenes2 = CLASS()
 Scenes2.__init__ = function(self)
  self.scenes = D{["scene 2,0"]=D{["null"]=L{}},["scene 2,1"]=D{["null"]=L{}},["scene 2,2"]=D{["null"]=L{}},["scene 2,3"]=D{["null"]=L{}},["scene 2,4"]=D{["null"]=L{}},["scene 2,5"]=D{["null"]=L{}},["scene 2,6"]=D{["null"]=L{}},["scene 2,7"]=D{["null"]=L{}}}
 end
 return {Scenes2=Scenes2}
end
MODULES["scenes3"] = function()
 local Scenes3
 Scenes3 = CLASS()
 Scenes3.__init__ = function(self)
  self.scenes = D{["scene 3,0"]=D{["null"]=L{}},["scene 3,1"]=D{["null"]=L{}},["scene 3,2"]=D{["null"]=L{}},["scene 3,3"]=D{["null"]=L{}},["scene 3,4"]=D{["null"]=L{}},["scene 3,5"]=D{["null"]=L{}},["scene 3,6"]=D{["null"]=L{}},["scene 3,7"]=D{["null"]=L{}}}
 end
 return {Scenes3=Scenes3}
end
MODULES["scenes4"] = function()
 local Scenes4
 Scenes4 = CLASS()
 Scenes4.__init__ = function(self)
  self.scenes = D{["scene 4,0"]=D{["null"]=L{}},["scene 4,1"]=D{["null"]=L{}},["scene 4,2"]=D{["null"]=L{}},["scene 4,3"]=D{["null"]=L{}},["scene 4,4"]=D{["null"]=L{}},["scene 4,5"]=D{["null"]=L{}},["scene 4,6"]=D{["null"]=L{}},["scene 4,7"]=D{["null"]=L{}}}
 end
 return {Scenes4=Scenes4}
end
MODULES["scenes5"] = function()
 local Scenes5
 Scenes5 = CLASS()
 Scenes5.__init__ = function(self)
  self.scenes = D{["scene 5,0"]=D{["null"]=L{}},["scene 5,1"]=D{["null"]=L{}},["scene 5,2"]=D{["null"]=L{}},["scene 5,3"]=D{["null"]=L{}},["scene 5,4"]=D{["null"]=L{}},["scene 5,5"]=D{["null"]=L{}},["scene 5,6"]=D{["null"]=L{}},["scene 5,7"]=D{["null"]=L{}}}
 end
 return {Scenes5=Scenes5}
end
MODULES["scenes6"] = function()
 local Scenes6
 Scenes6 = CLASS()
 Scenes6.__init__ = function(self)
  self.scenes = D{["scene -6,1"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,20},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["barriers"]=L{L{6,20},L{11,20},L{16,20},L{21,20},L{26,20},L{31,20},L{36,20},L{41,20},L{46,20},L{51,20},L{56,20},L{61,20}}},["scene 6,0"]=D{["walls"]=L{L{1,5},L{11,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{1,15},L{36,15},L{56,15},L{1,20},L{11,20},L{46,20},L{1,25},L{36,25},L{56,25},L{1,30},L{1,35},L{6,35},L{11,35},L{16,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["water"]=L{L{21,5},L{26,5},L{21,10},L{26,10},L{21,15},L{26,15},L{21,20},L{26,20},L{21,25},L{26,25},L{21,30},L{26,30},L{21,35},L{26,35}},["doors"]=L{L{6,5}},["enemies"]=D{["zora"]=L{"S6E01"}}},["scene 6,1"]=D{["walls"]=L{L{1,5},L{6,5},L{41,5},L{51,5},L{61,5},L{66,5},L{41,15},L{51,20},L{41,25},L{1,35},L{6,35},L{11,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["water"]=L{L{21,5},L{26,5},L{21,10},L{26,10},L{21,15},L{26,15},L{21,25},L{26,25},L{21,30},L{26,30},L{21,35},L{26,35}},["bridges"]=L{L{21,20},L{26,20}},["enemies"]=D{["octorok"]=L{"S6E02","S6E03","S6E04"},["zora"]=L{"S6E05"}}},["scene 6,2"]=D{["walls"]=L{L{1,25},L{6,25},L{61,25},L{66,25},L{1,30},L{6,30},L{61,30},L{66,30},L{1,35},L{6,35},L{41,35},L{51,35},L{61,35},L{66,35}},["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{31,10},L{36,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15},L{31,15},L{41,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15},L{21,20},L{26,20},L{21,25},L{26,25},L{21,30},L{26,30},L{21,35},L{26,35}},["bridges"]=L{L{36,15}},["enemies"]=D{["octorok"]=L{"S6E06"},["zora"]=L{"S6E07"}}}}
 end
 return {Scenes6=Scenes6}
end
MODULES["scenes7"] = function()
 local Sprite, Scenes7
 Sprite = IMPORT("thumby").Sprite
 Scenes7 = CLASS()
 Scenes7.__init__ = function(self)
  self.fire_1 = BA(L{71,55,59,57,71,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,71,55,59,57,71})
  self.fire_2 = BA(L{69,55,27,58,71,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,69,55,27,58,71})
  self.fire = Sprite(40,7,ADD(self.fire_1,self.fire_2),16,19,1,nil,nil)
  self.scenes = D{["scene 7,0"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{66,5},L{66,5},L{66,10},L{41,15},L{66,15},L{11,20},L{26,20},L{51,20},L{41,25},L{66,25},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["tektite"]=L{"S7E01","S7E02","S7E03"}}},["scene -7,2"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,20},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["barriers"]=L{L{6,20},L{11,20},L{16,20},L{21,20},L{26,20},L{31,20},L{36,20},L{41,20},L{46,20},L{51,20},L{56,20},L{61,20}},["sprites"]=L{self.fire}},["scene 7,1"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{66,5},L{66,10},L{16,15},L{21,15},L{26,15},L{31,15},L{41,20},L{46,20},L{51,20},L{16,25},L{21,25},L{26,25},L{31,25},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{66,35}},["doors"]=L{L{31,5}},["enemies"]=D{["octorok"]=L{"S7E04","S7E05","S7E06"}}},["scene 7,2"]=D{["walls"]=L{L{1,35},L{1,25},L{6,25},L{11,25},L{1,30},L{6,30},L{11,30},L{1,35},L{6,35},L{11,35}},["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15}},["bushes"]=L{L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{41,15},L{51,15},L{56,15},L{41,25},L{51,25},L{56,25},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S7E07","S7E08","S7E09"},["zora"]=L{"S7E10"}}},["scene 7,3"]=D{["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{31,10},L{36,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15},L{31,15},L{36,15},L{41,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15},L{1,20},L{6,20},L{11,20},L{16,20},L{21,20},L{26,20},L{1,25},L{6,25},L{11,25},L{16,25},L{21,25},L{26,25},L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35}},["bushes"]=L{L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["zora"]=L{"S7E11"}}}}
 end
 return {Sprite=Sprite, Scenes7=Scenes7}
end
MODULES["scenes8"] = function()
 local Sprite, Sword, Scenes8
 Sprite = IMPORT("thumby").Sprite
 Sword = CLASS()
 Sword.__init__ = function(self,direction,x,y)
  self.sword = true
  self.x = x
  self.y = y
  self.item_type = "sword"
  self.direction = direction
  self.item = BA(L{31,23,0,23,31})
  self.sword_up = BA(L{31,23,0,23,31})
  self.sprite = Sprite(5,5,self.sword_up,self.x,self.y,1,nil,nil)
  self.sword_sprite = Sprite(5,5,self.sword_up,self.x,self.y,1,nil,nil)
 end
 Scenes8 = CLASS()
 Scenes8.__init__ = function(self)
  self.dangerous_map = BA(L{127,10,40,26,127,94,40,94,127,126,27,104,30,127,15,56,58,125,95,41,94,121,15,104,30,121,15,24,58,121,63,72,73,123,127,104,12,105,127,24,106,24,127,8,91,40,127,11,24,62,127,127,46,8,46,127,109,10,109,63})
  self.dangerous = Sprite(60,7,self.dangerous_map,6,11,1,nil,nil)
  self.dude_1 = BA(L{71,55,59,57,71,127,127,127,127,127,127,127,127,127,127,127,127,71,25,34,34,25,71,127,127,127,127,127,127,127,127,127,127,127,127,71,55,59,57,71})
  self.dude_2 = BA(L{69,55,27,58,71,127,127,127,127,127,127,127,127,127,127,127,127,71,25,34,34,25,71,127,127,127,127,127,127,127,127,127,127,127,127,69,55,27,58,71})
  self.dude = Sprite(40,7,ADD(self.dude_1,self.dude_2),16,19,1,nil,nil)
  self.fire_1 = BA(L{71,55,59,57,71,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,71,55,59,57,71})
  self.fire_2 = BA(L{69,55,27,58,71,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,127,69,55,27,58,71})
  self.fire = Sprite(40,7,ADD(self.fire_1,self.fire_2),16,19,1,nil,nil)
  self.dungeon_1_entrance_map = BA(L{254,249,3,252,254,22,22,29,22,22,253,254,1,191,223,3,1,0,1,1,0,0,0,0,0,1,1,0,1,3})
  self.dungeon_1_entrance = Sprite(15,10,self.dungeon_1_entrance_map,26,15,1,nil,nil)
  self.scenes = D{["scene -8,1"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,20},L{66,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["barriers"]=L{L{6,20},L{11,20},L{16,20},L{21,20},L{26,20},L{31,20},L{36,20},L{41,20},L{46,20},L{51,20},L{56,20},L{61,20}},["items"]=L{Sword("up",33,27)},["sprites"]=L{self.dangerous,self.dude,self.fire}},["scene 8,0"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{21,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{6,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15},L{1,25},L{61,25},L{66,25},L{1,30},L{6,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["doors"]=L{L{16,10}}},["scene 8,1"]=D{["walls"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{41,10},L{66,10},L{11,15},L{21,15},L{51,15},L{11,25},L{21,25},L{51,25},L{1,30},L{41,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S8E01","S8E02","S8E03"}}},["scene 8,2"]=D{["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{16,15},L{46,15},L{56,15},L{66,15},L{26,20},L{16,25},L{46,25},L{56,25},L{66,25},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S8E04","S8E05"}}},["scene 8,3"]=D{["walls"]=L{L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{31,10},L{36,10},L{41,10},L{46,10},L{51,10},L{56,10},L{61,10},L{66,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15},L{31,15},L{36,15},L{41,15},L{46,15},L{51,15},L{56,15},L{61,15},L{66,15}},["bushes"]=L{L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{31,30},L{36,30},L{41,30},L{46,30},L{51,30},L{56,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["zora"]=L{"S8E06"}}},["scene 8,4"]=D{["dungeon"]=L{},["walls"]=L{L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{31,5},L{36,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{6,10},L{61,10},L{6,15},L{61,15},L{6,20},L{6,25},L{61,25},L{6,30},L{61,30},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35}},["barriers"]=L{L{26,15},L{31,15},L{36,15},L{16,15},L{46,15},L{16,20},L{46,20},L{26,20},L{36,20}},["water"]=L{L{1,5},L{66,5},L{1,10},L{66,10},L{1,15},L{66,15},L{1,20},L{1,25},L{66,25},L{1,30},L{66,30},L{1,35},L{66,35}},["bridges"]=L{L{66,20}},["doors"]=L{L{31,20}},["trees"]=L{L{16,15},L{46,15},L{16,20},L{46,20}},["sprites"]=L{self.dungeon_1_entrance},["enemies"]=D{["octorok"]=L{"S8E07"}}}}
 end
 return {Sprite=Sprite, Sword=Sword, Scenes8=Scenes8}
end
MODULES["scenes9"] = function()
 local Scenes9
 Scenes9 = CLASS()
 Scenes9.__init__ = function(self)
  self.scenes = D{["scene 9,0"]=D{["walls"]=L{L{1,5},L{1,10},L{1,15},L{1,25},L{1,30},L{1,35}},["bushes"]=L{L{6,5},L{16,5},L{26,5},L{46,5},L{56,5},L{66,5},L{26,15},L{46,15},L{56,15},L{16,20},L{26,25},L{46,25},L{56,25},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{31,35},L{36,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S9E01","S9E02","S9E03"}}},["scene 9,1"]=D{["walls"]=L{L{1,5},L{1,10},L{1,30},L{1,35}},["bushes"]=L{L{6,5},L{16,5},L{26,5},L{46,5},L{56,5},L{66,5},L{66,10},L{16,15},L{46,15},L{56,15},L{26,20},L{16,25},L{46,25},L{56,25},L{66,30},L{6,35},L{16,35},L{26,35},L{46,35},L{56,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S9E04","S9E05"}}},["scene 9,2"]=D{["bushes"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{66,10},L{1,15},L{16,15},L{46,15},L{56,15},L{26,20},L{1,25},L{16,25},L{46,25},L{56,25},L{66,30},L{1,35},L{6,35},L{16,35},L{26,35},L{46,35},L{56,35},L{66,35}},["enemies"]=D{["octorok"]=L{"S9E06","S9E07"}}},["scene 9,3"]=D{["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15}},["bushes"]=L{L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{61,10},L{66,10},L{61,15},L{66,15},L{61,20},L{66,20},L{61,25},L{66,25},L{1,30},L{6,30},L{61,30},L{66,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["enemies"]=D{["leever"]=L{"S9E08","S9E09"},["zora"]=L{"S9E10"}}},["scene 9,4"]=D{["water"]=L{L{1,5},L{6,5},L{11,5},L{16,5},L{21,5},L{26,5},L{1,10},L{6,10},L{11,10},L{16,10},L{21,10},L{26,10},L{1,15},L{6,15},L{11,15},L{16,15},L{21,15},L{26,15},L{1,25},L{6,25},L{11,25},L{16,25},L{21,25},L{26,25},L{1,30},L{6,30},L{11,30},L{16,30},L{21,30},L{26,30},L{1,35},L{6,35},L{11,35},L{16,35},L{21,35},L{26,35}},["bushes"]=L{L{41,5},L{46,5},L{51,5},L{56,5},L{61,5},L{66,5},L{46,10},L{66,10},L{56,15},L{66,15},L{66,20},L{56,25},L{66,25},L{46,30},L{66,30},L{41,35},L{46,35},L{51,35},L{56,35},L{61,35},L{66,35}},["bridges"]=L{L{1,20},L{6,20},L{11,20},L{16,20},L{21,20},L{26,20}},["enemies"]=D{["octorok"]=L{"S9E11","S9E12","S9E13","S9E14"},["zora"]=L{"S9E15"}}}}
 end
 return {Scenes9=Scenes9}
end

-- ===== запуск =====
local function run()
  speaker = peripheral and peripheral.find("speaker")
  math.randomseed(os.epoch("utc"))
  out.setBackgroundColor(colors.black)
  out.clear()
  while true do
    loaded, held, latch = {}, {}, {}
    local ok, err = pcall(IMPORT, "Thelda")
    if not ok then
      if err == "QUIT" then return end
      if err ~= "RESET" then error(err, 0) end
    end
  end
end

local tw, th = out.getSize()
local ok, err = true, nil
if tw < 36 or th < 14 then ok, err = false, "Нужен экран минимум 36x14 символов"
else ok, err = pcall(run) end
out.setBackgroundColor(colors.black)
out.setTextColor(colors.white)
out.clear()
out.setCursorPos(1, 1)
if not ok then printError(err) end
