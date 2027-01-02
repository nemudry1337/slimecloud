-- tg.lua : Telegram (bot) client for CC:Tweaked
local CFG = ".tg_config"

if not http then error("HTTP API is disabled in the CC:Tweaked config", 0) end

-- config
local cfg = {}
if fs.exists(CFG) then
  local f = fs.open(CFG, "r")
  cfg = textutils.unserialize(f.readAll()) or {}
  f.close()
end
cfg.chats = cfg.chats or {}
cfg.offset = cfg.offset or 0
cfg.ru = nil
-- pack = CCCyrillic resource pack, lat = translit (without the pack)
if cfg.font ~= "lat" then cfg.font = "pack" end

local function save()
  local f = fs.open(CFG, "w")
  if f then f.write(textutils.serialize(cfg)) f.close() end
end

-- Inside the program text is stored as Windows-1251 bytes
local function cp(code)
  if code >= 0x410 and code <= 0x44F then return string.char(code - 0x350) end
  if code == 0x401 then return "\168" end
  if code == 0x451 then return "\184" end
  if code < 128 then return string.char(code) end
  if code >= 0xDC00 and code <= 0xDFFF then return "" end
  return "?"
end

local function utfToCp(s)
  return (s:gsub("([\194-\244])([\128-\191]+)", function(a, rest)
    local b = a:byte()
    if b <= 0xDF then return cp((b - 0xC0) * 64 + rest:byte(1) - 128) end
    return "?"
  end))
end

-- decode the JSON answer to Windows-1251 before parsing
local function decodeBody(s)
  s = s:gsub("\\u(%x%x%x%x)", function(h)
    local code = tonumber(h, 16)
    if code >= 128 then return cp(code) end
  end)
  return utfToCp(s)
end

local LAT = {"a","b","v","g","d","e","zh","z","i","j","k","l","m","n","o","p",
  "r","s","t","u","f","h","c","ch","sh","sch","'","y","'","e","yu","ya"}

local function translit(s)
  return (s:gsub("[\128-\255]", function(c)
    local b = c:byte()
    if b == 168 or b == 184 then return "yo" end
    if b < 192 then return "?" end
    local l = LAT[(b - 192) % 32 + 1]
    if b < 224 then l = l:sub(1, 1):upper() .. l:sub(2) end
    return l
  end))
end

-- interface texts, Windows-1251
local TEXT = {
  en = {
    token = "Bot token from @BotFather (Ctrl+V):",
    error = "Error: ",
    badtoken = "bad token",
    nochat = "No chat. Use /id NUMBER",
    media = "[media]",
    nochats = "No chats yet",
    useto = "Use /chats, then /to N",
    useid = "Use: /id 123456789",
    looking = "Looking for the chat...",
    chat = "Chat: ",
    notfound = "Chat not found. Add the bot to it and send /start there.",
    help1 = "/id NUMBER  /chats  /to N  /font  /clear  /logout  /exit",
    help2 = "/ru /en - interface language",
    start = "Type /help for commands",
    bad = "Bad answer, retrying...",
    me = "Me: ",
    notsent = "Not sent: ",
    net = "Network: ",
    font = "Font: ",
    lang = "Language: English",
  },
  ru = {
    token = "\210\238\234\229\237 \225\238\242\224 \238\242 @BotFather (Ctrl+V):",
    error = "\206\248\232\225\234\224: ",
    badtoken = "\237\229\226\229\240\237\251\233 \242\238\234\229\237",
    nochat = "\205\229\242 \247\224\242\224. \194\226\229\228\232\242\229 /id \205\206\204\197\208",
    media = "[\226\235\238\230\229\237\232\229]",
    nochats = "\215\224\242\238\226 \239\238\234\224 \237\229\242",
    useto = "\194\226\229\228\232\242\229 /chats, \239\238\242\238\236 /to N",
    useid = "\207\240\232\236\229\240: /id 123456789",
    looking = "\200\249\243 \247\224\242...",
    chat = "\215\224\242: ",
    notfound = "\215\224\242 \237\229 \237\224\233\228\229\237. \196\238\225\224\226\252\242\229 \242\243\228\224 \225\238\242\224 \232 \238\242\239\240\224\226\252\242\229 /start.",
    help1 = "/id \205\206\204\197\208  /chats  /to N  /font  /clear  /logout  /exit",
    help2 = "/ru /en - \255\231\251\234 \232\237\242\229\240\244\229\233\241\224",
    start = "\202\238\236\224\237\228\251: /help",
    bad = "\207\235\238\245\238\233 \238\242\226\229\242, \239\238\226\242\238\240\255\254...",
    me = "\223: ",
    notsent = "\205\229 \238\242\239\240\224\226\235\229\237\238: ",
    net = "\209\229\242\252: ",
    font = "\216\240\232\244\242: ",
    lang = "\223\231\251\234: \240\243\241\241\234\232\233",
  },
}
cfg.lang = cfg.lang or "ru"
local function L(key) return TEXT[cfg.lang][key] end

local function enc(s)
  return (tostring(s):gsub("[^%w%-_%.~]", function(c)
    return string.format("%%%02X", c:byte())
  end))
end

local function parse(handle)
  local body = handle.readAll()
  handle.close()
  return textutils.unserializeJSON(decodeBody(body or ""))
end

-- token
local function api(method)
  return "https://api.telegram.org/bot" .. cfg.token .. "/" .. method
end

-- screen
local log, scroll = {}, 0
local input = ""

local unread, notice = {}, nil
local reply = nil                -- message being answered

-- local message database: one line per message = chat, color, text
local HIST = ".tg_history"
local MAX_PER_CHAT = 100       -- messages lines kept for every chat
local MAX_BYTES = 32 * 1024    -- size limit of the file on disk
local counts, size = {}, 0

local function record(m)
  return m[3] .. "\t" .. m[2] .. "\t" .. m[1] .. (m[4] and "\1" .. m[4] or "") .. "\n"
end

-- drop the oldest lines and rewrite the file
local function compact()
  local keep, data, seen, total, system = {}, {}, {}, 0, 0
  for i = #log, 1, -1 do
    local m = log[i]
    if m[3] then
      local n, line = (seen[m[3]] or 0) + 1, record(m)
      -- cut a bit below the limits so this does not run on every message
      if n <= MAX_PER_CHAT * 0.8 and total + #line <= MAX_BYTES * 0.75 then
        seen[m[3]], total = n, total + #line
        table.insert(keep, 1, m)
        table.insert(data, 1, line)
      end
    elseif system < 30 then
      system = system + 1
      table.insert(keep, 1, m)
    end
  end
  log, counts, size = keep, seen, total
  pcall(function()
    if fs.exists(HIST) then fs.delete(HIST) end
    local f = fs.open(HIST, "wb")
    if f then
      f.write(table.concat(data))
      f.close()
    end
  end)
end

local function store(m)
  local line = record(m)
  counts[m[3]] = (counts[m[3]] or 0) + 1
  size = size + #line
  if counts[m[3]] > MAX_PER_CHAT or size > MAX_BYTES then
    compact()
    return
  end
  local ok = pcall(function()
    local f = fs.open(HIST, "ab")
    f.write(line)
    f.close()
  end)
  if not ok then compact() end   -- the disk is probably full
end

local function loadHistory()
  if not fs.exists(HIST) then return end
  local f = fs.open(HIST, "rb")
  if not f then return end
  local data = f.readAll() or ""
  f.close()
  for chat, ink, text in data:gmatch("(%-?%d+)\t(%d+)\t([^\n]*)\n") do
    local body, mid = text:match("^(.-)\1(%d+)$")
    log[#log + 1] = {body or text, tonumber(ink), chat, tonumber(mid)}
    counts[chat] = (counts[chat] or 0) + 1
    size = size + #chat + #ink + #text + 3
  end
  if size > MAX_BYTES then compact() end
end

local function clearHistory(chat)
  for i = #log, 1, -1 do
    if log[i][3] == chat then table.remove(log, i) end
  end
  compact()
end

local function add(text, color, chat, mid)
  for line in (tostring(text) .. "\n"):gmatch("(.-)\n") do
    local m = {line, color or colors.white, chat, mid}
    log[#log + 1] = m
    if chat then store(m) end
  end
  if #log > 1000 then compact() end
  scroll = 0
end

local function color(c)
  if term.isColor() then return c end
  if c == colors.blue or c == colors.black then return colors.black end
  return colors.white
end

-- split one message into screen lines, breaking at spaces
local function wrap(text, w)
  if cfg.font == "lat" then text = translit(text) end
  local out = {}
  while #text > w do
    local stop = w
    for i = w, 2, -1 do
      if text:sub(i, i) == " " then stop = i break end
    end
    out[#out + 1] = text:sub(1, stop)
    text = text:sub(stop + 1)
  end
  out[#out + 1] = text
  return out
end

-- network
local pollUrl, sending, counter = nil, {}, 0

local function poll()
  counter = counter + 1
  pollUrl = api("getUpdates") .. "?timeout=20&limit=10&offset=" .. cfg.offset .. "&n=" .. counter
  http.request({url = pollUrl, binary = true})
end

local function send(text)
  if not cfg.to then
    add(L("nochat"), colors.red)
    return
  end
  local out = text:gsub("[\128-\255]", function(c)
    local b = c:byte()
    if b >= 192 then return utf8.char(b + 0x350) end
    if b == 168 then return utf8.char(0x401) end
    if b == 184 then return utf8.char(0x451) end
    return "?"
  end)
  if out == "" then return end
  counter = counter + 1
  local url = api("sendMessage") .. "?n=" .. counter
  local answer = reply and reply.chat == cfg.to and reply or nil
  reply = nil
  local extra = ""
  if answer then
    extra = "&reply_parameters=" .. enc(string.format('{"message_id":%d,"allow_sending_without_reply":true}', answer.id))
  end
  sending[url] = {text, cfg.to, answer and answer.name}
  http.request({
    url = url,
    method = "POST",
    body = "chat_id=" .. enc(cfg.to) .. "&text=" .. enc(out) .. extra,
    headers = {["Content-Type"] = "application/x-www-form-urlencoded"},
    binary = true,
  })
end

local function fullName(u)
  if not u then return nil end
  local name = u.first_name or u.username or "?"
  if u.last_name then name = name .. " " .. u.last_name end
  return name
end

-- text for every kind of Telegram message
local function tr(ru, en) return cfg.lang == "ru" and ru or en end

local function clock(sec)
  sec = sec or 0
  return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

local function fileSize(n)
  if not n then return "" end
  if n >= 1048576 then return string.format(" %.1f MB", n / 1048576) end
  return string.format(" %d KB", math.ceil(n / 1024))
end

local function content(m)
  if m.text then return m.text end
  local out
  if m.photo then out = tr("[\244\238\242\238]", "[photo]")
  elseif m.sticker then out = tr("[\241\242\232\234\229\240]", "[sticker]")
  elseif m.animation then out = "[GIF]"   -- GIFs also carry "document", so check first
  elseif m.video then out = tr("[\226\232\228\229\238 ", "[video ") .. clock(m.video.duration) .. "]"
  elseif m.video_note then out = tr("[\234\240\243\230\238\234 ", "[video note ") .. clock(m.video_note.duration) .. "]"
  elseif m.voice then out = tr("[\227\238\235\238\241\238\226\238\229 ", "[voice ") .. clock(m.voice.duration) .. "]"
  elseif m.audio then
    out = tr("[\236\243\231\251\234\224: ", "[audio: ") .. (m.audio.title or m.audio.file_name or "?") .. " " .. clock(m.audio.duration) .. "]"
  elseif m.document then
    out = tr("[\244\224\233\235: ", "[file: ") .. (m.document.file_name or "?") .. fileSize(m.document.file_size) .. "]"
  elseif m.venue then
    out = tr("[\236\229\241\242\238: ", "[venue: ") .. (m.venue.title or "?") .. ", " .. (m.venue.address or "") .. "]"
  elseif m.location then
    out = string.format("%s %.5f, %.5f]", tr("[\227\229\238\239\238\231\232\246\232\255:", "[location:"), m.location.latitude, m.location.longitude)
  elseif m.contact then
    out = tr("[\234\238\237\242\224\234\242: ", "[contact: ") .. (m.contact.first_name or "") .. " " .. (m.contact.phone_number or "") .. "]"
  elseif m.poll then
    out = tr("[\238\239\240\238\241] ", "[poll] ") .. (m.poll.question or "")
    for i, o in ipairs(m.poll.options or {}) do out = out .. "\n" .. i .. ") " .. o.text end
  elseif m.dice then out = tr("[\234\243\225\232\234: ", "[dice: ") .. tostring(m.dice.value) .. "]"
  elseif m.new_chat_members then
    local names = {}
    for _, u in ipairs(m.new_chat_members) do names[#names + 1] = u.first_name or "?" end
    out = tr("* \226\238\248\235\232: ", "* joined: ") .. table.concat(names, ", ")
  elseif m.left_chat_member then out = tr("* \226\251\248\229\235: ", "* left: ") .. (m.left_chat_member.first_name or "?")
  elseif m.new_chat_title then out = tr("* \237\238\226\238\229 \237\224\231\226\224\237\232\229: ", "* new title: ") .. m.new_chat_title
  elseif m.new_chat_photo then out = tr("* \237\238\226\238\229 \244\238\242\238 \247\224\242\224", "* new chat photo")
  elseif m.pinned_message then
    out = tr("* \231\224\234\240\229\239\235\229\237\238: ", "* pinned: ") .. (m.pinned_message.text or m.pinned_message.caption or "...")
  else out = tr("[\228\240\243\227\238\229 \241\238\238\225\249\229\237\232\229]", "[other message]") end
  if m.caption then out = out .. " " .. m.caption end
  return out
end

local function describe(m, edited)
  local lines = {}
  local from = m.forward_origin
  if from then
    local u = from.sender_user
    local name = u and u.first_name or from.sender_user_name
      or (from.chat or from.sender_chat or {}).title or "?"
    lines[#lines + 1] = tr("\239\229\240\229\241\235\224\237\238 \238\242 ", "forwarded from ") .. name
  end
  local r = m.reply_to_message
  if r and not r.forum_topic_created then
    local quote = (r.from and r.from.first_name or "?") .. ": " .. content(r):gsub("\n", " ")
    if #quote > 40 then quote = quote:sub(1, 37) .. "..." end
    lines[#lines + 1] = "> " .. quote
  end
  lines[#lines + 1] = (edited and tr("(\232\231\236\229\237\229\237\238) ", "(edited) ") or "") .. content(m)
  return table.concat(lines, "\n")
end

local function receive(res)
  for _, u in ipairs(res.result) do
    cfg.offset = u.update_id + 1
    local edited = u.edited_message or u.edited_channel_post
    local m = u.message or u.channel_post or edited
    if m and m.chat then
      local id = string.format("%.0f", m.chat.id)
      local who = fullName(m.from) or m.sender_chat and m.sender_chat.title or m.chat.title or "?"
      cfg.chats[id] = m.chat.title or fullName(m.chat.first_name and m.chat or m.from) or id
      cfg.to = cfg.to or id
      local text = describe(m, edited ~= nil)
      add(who .. "  " .. os.date("%H:%M", m.date), colors.lime, id, m.message_id)
      add("  " .. text:gsub("\n", "\n  "), colors.white, id)
      if id ~= cfg.to then
        unread[id] = (unread[id] or 0) + 1
        notice = {id = id, text = cfg.chats[id] .. " | " .. who .. ": " .. text:gsub("\n", " ")}
      end
      local speaker = peripheral.find("speaker")
      if speaker then speaker.playNote("bell", 1, 18) end
    end
  end
  save()
end

local ids = {}
local probes, left, found = {}, 0, false

-- the id may be shown without "-" or "-100", so try every form
local function openChat(arg)
  local raw = arg:gsub("[^%d%-]", "")
  if raw == "" then
    add(L("useid"), colors.red)
    return
  end
  local forms = {raw}
  if raw:sub(1, 1) ~= "-" then forms = {raw, "-" .. raw, "-100" .. raw} end
  probes, left, found = {}, #forms, false
  for _, id in ipairs(forms) do
    counter = counter + 1
    local url = api("getChat") .. "?chat_id=" .. id .. "&n=" .. counter
    probes[url] = id
    http.request({url = url, binary = true})
  end
  add(L("looking"), colors.cyan)
end

local function probed(url, res)
  local id = probes[url]
  probes[url] = nil
  left = left - 1
  if res and res.ok and not found then
    found = true
    local c = res.result
    cfg.to = id
    cfg.chats[id] = c.title or c.first_name or id
    add(L("chat") .. cfg.chats[id], colors.cyan)
    save()
  elseif left == 0 and not found then
    add(L("notfound"), colors.red)
  end
end

local function command(line)
  local cmd, arg = line:match("^/(%S+)%s*(.*)$")
  if cmd == "exit" then
    return true
  elseif cmd == "ru" or cmd == "en" then
    cfg.lang = cmd
    add(L("lang"), colors.cyan)
  elseif cmd == "clear" then
    clearHistory(cfg.to)
  elseif cmd == "id" then
    openChat(arg)
  elseif cmd == "font" then
    cfg.font = cfg.font == "pack" and "lat" or "pack"
    add(L("font") .. cfg.font, colors.cyan)
  elseif cmd == "chats" then
    ids = {}
    for id, name in pairs(cfg.chats) do
      ids[#ids + 1] = id
      add(#ids .. ". " .. name, colors.cyan)
    end
    if #ids == 0 then add(L("nochats"), colors.cyan) end
  elseif cmd == "to" then
    local id = ids[tonumber(arg)]
    if id then cfg.to = id else add(L("useto"), colors.red) end
  elseif cmd == "logout" then
    fs.delete(CFG)
    fs.delete(HIST)
    cfg.token = nil
    return true
  else
    add(L("help1"), colors.cyan)
    add(L("help2"), colors.cyan)
  end
  save()
end

-- Mac OS 9 "Platinum" look
local function T(ru, en) return cfg.lang == "ru" and ru or en end

local menu, dialog, hits = nil, nil, {}

local function put(x, y, text, fg, bg)
  if cfg.font == "lat" then text = translit(text) end
  if not term.isColor() then
    local function mono(c) return (c == colors.white or c == colors.lightGray) and colors.white or colors.black end
    fg, bg = mono(fg), mono(bg)
    if fg == bg then fg = bg == colors.white and colors.black or colors.white end
  end
  term.setCursorPos(x, y)
  term.setTextColor(fg)
  term.setBackgroundColor(bg)
  term.write(text)
end

local function zone(x, y, w, action)
  hits[#hits + 1] = {x = x, y = y, w = w, action = action}
end

local function button(x, y, label, action, main)
  local text = " " .. label .. " "
  put(x, y, text, main and colors.white or colors.black, main and colors.blue or colors.white)
  zone(x, y, #text, action)
  return #text
end

local function askId()
  dialog = {title = T("\206\242\234\240\251\242\252 \247\224\242", "Open chat"), value = "",
    text = {T("\194\226\229\228\232\242\229 ID \247\224\242\224:", "Type the chat ID:")},
    ok = function(v) openChat(v) end}
end

local function about()
  dialog = {title = T("\207\238\236\238\249\252", "Help"), text = {
    T("\207\232\248\232\242\229 \232 \230\236\232\242\229 Enter.", "Type and press Enter."),
    T("\215\224\242\251: \236\229\237\254 \226\226\229\240\245\243.", "Chats: the top menu."),
    T("\223\231\251\234 \226\226\238\228\224 \236\229\237\255\229\242\241\255", "Switch the layout"),
    T("\226 \241\224\236\238\233 \241\232\241\242\229\236\229.", "in the system itself."),
    T("\207\240\238\234\240\243\242\234\224: \234\238\235\184\241\232\234\238.", "Scroll: mouse wheel."),
  }}
end

local quit = false

local function setLang(lang)
  cfg.lang = lang
  save()
end

local function menuItems(name)
  if name == "file" then
    return {
      {T("\206\242\234\240\251\242\252 \239\238 ID...", "Open by ID..."), askId},
      {T("\206\247\232\241\242\232\242\252 \253\242\238\242 \247\224\242", "Clear this chat"), function() clearHistory(cfg.to) end},
      {T("\211\228\224\235\232\242\252 \242\238\234\229\237", "Forget token"), function() fs.delete(CFG) fs.delete(HIST) quit = true end},
      {T("\194\251\233\242\232", "Quit"), function() quit = true end},
    }
  elseif name == "chats" then
    local items = {}
    for id, title in pairs(cfg.chats) do
      items[#items + 1] = {(id == cfg.to and "\7 " or "  ") .. title .. (unread[id] and " (" .. unread[id] .. ")" or ""), function() cfg.to = id save() end}
    end
    while #items > 10 do table.remove(items) end
    items[#items + 1] = {T("\196\240\243\227\238\233 \247\224\242...", "Other chat..."), askId}
    return items
  end
  return {
    {"\208\243\241\241\234\232\233", function() setLang("ru") end},
    {"English", function() setLang("en") end},
  }
end

local function draw()
  local w, h = term.getSize()
  hits = {}
  term.setCursorBlink(false)
  term.setBackgroundColor(colors.white)
  term.clear()

  -- menu bar
  put(1, 1, string.rep(" ", w), colors.black, colors.lightGray)
  local x, menuX = 2, 1
  local titles = {{"file", T("\212\224\233\235", "File")}, {"chats", T("\215\224\242\251", "Chats")}, {"lang", T("\223\231\251\234", "Language")}, {"help", "?"}}
  for _, m in ipairs(titles) do
    local name, text = m[1], " " .. m[2] .. " "
    local open = menu == name
    if open then menuX = x end
    put(x, 1, text, open and colors.white or colors.black, open and colors.blue or colors.lightGray)
    zone(x, 1, #text, function()
      if name == "help" then menu = nil about() else menu = (not open) and name or nil end
    end)
    x = x + #text
  end
  -- current chat on the right of the menu bar
  local chat = cfg.to and (cfg.chats[cfg.to] or cfg.to) or T("\205\229\242 \247\224\242\224", "No chat")
  if w - x > 2 then
    chat = chat:sub(1, w - x - 1)
    put(w - #chat, 1, chat, colors.blue, colors.lightGray)
  end

  local lines = {}
  if cfg.to then unread[cfg.to] = nil end
  if notice and not unread[notice.id] then notice = nil end
  for _, m in ipairs(log) do
    if not m[3] or m[3] == cfg.to then for _, part in ipairs(wrap(m[1], w - 3)) do lines[#lines + 1] = {part, m[2], m} end end
  end
  local top, fit = 2, h - 4
  scroll = math.max(0, math.min(scroll, #lines - fit))
  local first = math.max(1, #lines - fit + 1 - scroll)
  local ink = {[colors.white] = colors.black, [colors.lime] = colors.blue,
    [colors.lightGray] = colors.green, [colors.cyan] = colors.gray, [colors.red] = colors.red}
  for i = 0, fit - 1 do
    local l = lines[first + i]
    if l then
      put(2, top + i, l[1], ink[l[2]] or colors.black, colors.white)
      local m = l[3]
      if m[4] then
        zone(1, top + i, w - 1, function()
          reply = {chat = m[3], id = m[4], name = m[1]:match("^(.-)  %d%d:%d%d$") or m[1]}
        end)
      end
    end
  end

  -- scroll bar
  for y = top, top + fit - 1 do put(w, y, " ", colors.black, colors.lightGray) end
  put(w, top, "\30", colors.black, colors.gray)
  zone(w, top, 1, function() scroll = scroll + 3 end)
  put(w, top + fit - 1, "\31", colors.black, colors.gray)
  zone(w, top + fit - 1, 1, function() scroll = scroll - 3 end)

  -- input field and buttons
  put(1, h - 2, string.rep("\140", w), colors.gray, colors.lightGray)
  put(1, h - 1, string.rep(" ", w), colors.black, colors.lightGray)
  if reply and reply.chat == cfg.to then
    local text = (T(" \206\242\226\229\242 \228\235\255: ", " Reply to: ") .. reply.name):sub(1, w - 4)
    put(1, h - 2, text .. string.rep(" ", w - #text), colors.white, colors.blue)
    put(w - 2, h - 2, " x ", colors.black, colors.white)
    zone(w - 2, h - 2, 3, function() reply = nil end)
  elseif notice then
    local text = (" \7 " .. notice.text):sub(1, w)
    put(1, h - 2, text .. string.rep(" ", w - #text), colors.white, colors.blue)
    local id = notice.id
    zone(1, h - 2, w, function() cfg.to, scroll, notice = id, 0, nil save() end)
  end
  local label = w >= 40 and T("\206\242\239\240\224\226\232\242\252", "Send") or "\16"
  local fieldW = w - #label - 5
  local shown, fg = input, colors.black
  if shown == "" then shown, fg = T("\205\224\239\232\248\232\242\229 \241\238\238\225\249\229\237\232\229...", "Type a message..."), colors.gray end
  shown = shown:sub(-(fieldW - 1))
  put(2, h - 1, shown .. string.rep(" ", fieldW - #shown), fg, colors.white)
  button(w - #label - 2, h - 1, label, function()
    local line = input
    input = ""
    if line:sub(1, 1) == "/" then
      if command(line) then quit = true end
    elseif line ~= "" then
      send(line)
    end
  end, true)

  put(1, h, string.rep(" ", w), colors.black, colors.lightGray)
  local used = -1
  local count = 0
  for _, n in pairs(unread) do count = count + n end
  used = used + button(3 + used, h, T("\215\224\242\251", "Chats") .. (count > 0 and " (" .. count .. ")" or ""), function() menu = "chats" end)
  if w >= 40 then
    put(used + 5, h, T("Enter - \238\242\239\240\224\226\232\242\252", "Enter - send"), colors.gray, colors.lightGray)
  end

  -- drop-down menu
  if menu then
    local items, width = menuItems(menu), 12
    for _, it in ipairs(items) do width = math.max(width, math.min(#it[1] + 2, w - 2)) end
    menuX = math.min(menuX, w - width)
    hits = {table.unpack(hits, 1, #titles)}
    for i, it in ipairs(items) do
      local text = (" " .. it[1]):sub(1, width)
      put(menuX, 1 + i, text .. string.rep(" ", width - #text), colors.black, colors.lightGray)
      put(menuX + width, 1 + i, "\149", colors.gray, colors.white)
      zone(menuX, 1 + i, width, function() menu = nil it[2]() end)
    end
  end

  -- dialog window
  local cursorX, cursorY
  if dialog then
    hits = {}
    local dw = w
    local dh = #dialog.text + (dialog.value and 6 or 4)
    local dx, dy = 1, 1
    for i = 1, h do put(1, i, string.rep(" ", w), colors.black, colors.lightGray) end
    for i = 0, dh - 1 do put(dx, dy + i, string.rep(" ", dw), colors.black, colors.lightGray) end
    put(dx, dy, string.rep(" ", dw), colors.white, colors.blue)
    put(dx + 1, dy, dialog.title:sub(1, dw - 2), colors.white, colors.blue)
    for i, text in ipairs(dialog.text) do put(dx + 2, dy + 1 + i, text:sub(1, dw - 4), colors.black, colors.lightGray) end
    if dialog.value then
      local v = dialog.secret and string.rep("*", #dialog.value) or dialog.value
      v = v:sub(-(dw - 5))
      cursorX, cursorY = dx + 2 + #v, dy + #dialog.text + 3
      put(dx + 2, cursorY, v .. string.rep(" ", dw - 4 - #v), colors.black, colors.white)
    end
    local function accept()
      local d = dialog
      if not d.keep then dialog = nil end
      if d.ok then d.ok(d.value) end
    end
    dialog.accept = accept
    button(dx + dw - 6, dy + dh - 1, "OK", accept, true)
    if dialog.value and not dialog.keep then
      local cancel = T("\206\242\236\229\237\224", "Cancel")
      button(dx + dw - 9 - #cancel, dy + dh - 1, cancel, function() dialog = nil end)
    end
  elseif not menu then
    cursorX, cursorY = 2 + (input == "" and 0 or #shown), h - 1
  end
  if cursorX then
    term.setCursorPos(cursorX, cursorY)
    term.setTextColor(colors.black)
    term.setCursorBlink(true)
  end
end

-- first start: ask for the bot token
local checkUrl
local function askToken(problem)
  dialog = {title = T("\196\238\225\240\238 \239\238\230\224\235\238\226\224\242\252!", "Welcome!"), value = "", secret = true, keep = true,
    text = {T("\194\241\242\224\226\252\242\229 \242\238\234\229\237 \225\238\242\224", "Paste the bot token"),
      T("\238\242 @BotFather (Ctrl+V)", "from @BotFather (Ctrl+V)"), problem or ""},
    ok = function(v)
      if v == "" then return end
      cfg.token = v:gsub("%s", "")
      checkUrl = api("getMe")
      dialog.text[3] = T("\207\240\238\226\229\240\255\254...", "Checking...")
      http.request({url = checkUrl, binary = true})
    end}
end

local retry
local function connected()
  add(L("start"), colors.cyan)
  poll()
end

local function handle(e, a, b, c)
  if e == "char" or e == "paste" then
    if dialog then
      if dialog.value then dialog.value = dialog.value .. a end
    else input = input .. a end
  elseif e == "key" then
    local enter = a == keys.enter or a == keys.numPadEnter
    if dialog then
      if enter and dialog.accept then dialog.accept()
      elseif a == keys.backspace and dialog.value then dialog.value = dialog.value:sub(1, -2) end
    elseif a == keys.backspace then
      input = input:sub(1, -2)
    elseif enter then
      local line = input
      input, menu = "", nil
      if line:sub(1, 1) == "/" then
        if command(line) then quit = true end
      elseif line ~= "" then
        send(line)
      end
    elseif a == keys.pageUp or a == keys.up then
      scroll = scroll + 3
    elseif a == keys.pageDown or a == keys.down then
      scroll = scroll - 3
    end
  elseif e == "mouse_click" then
    for i = #hits, 1, -1 do
      local z = hits[i]
      if b >= z.x and b < z.x + z.w and c == z.y then z.action() return end
    end
    menu = nil
  elseif e == "mouse_scroll" then
    scroll = scroll - a
  elseif e == "http_success" then
    if a == checkUrl then
      local res = parse(b)
      if res and res.ok then
        cfg.ok, dialog = true, nil
        save()
        connected()
      else
        askToken(L("badtoken"))
      end
    elseif a == pollUrl then
      local res = parse(b)
      if res and res.ok then
        receive(res)
        poll()
      else
        add(L("bad"), colors.red)
        retry = os.startTimer(5)
      end
    elseif probes[a] then
      probed(a, parse(b))
    elseif sending[a] then
      local res = parse(b)
      if sending[a][3] then add("> " .. sending[a][3], colors.cyan, sending[a][2]) end
      add(L((res and res.ok) and "me" or "notsent") .. sending[a][1], (res and res.ok) and colors.lightGray or colors.red, sending[a][2])
      sending[a] = nil
    end
  elseif e == "http_failure" then
    if c then c.close() end
    if a == checkUrl then
      askToken(L("error") .. tostring(b))
    elseif probes[a] then
      probed(a)
    elseif a == pollUrl then
      add(L("net") .. tostring(b), colors.red)
      retry = os.startTimer(5)
    elseif sending[a] then
      add(L("notsent") .. sending[a][1], colors.red, sending[a][2])
      sending[a] = nil
    end
  elseif e == "timer" and a == retry then
    poll()
  end
end

loadHistory()
if cfg.ok then connected() else askToken() end

local ok, err = pcall(function()
  while not quit do
    draw()
    local e, a, b, c = os.pullEventRaw()
    if e == "terminate" then break end
    handle(e, a, b, c)
  end
end)

term.setBackgroundColor(colors.black)
term.setTextColor(colors.white)
term.setCursorBlink(false)
term.clear()
term.setCursorPos(1, 1)
if not ok then error(err, 0) end
