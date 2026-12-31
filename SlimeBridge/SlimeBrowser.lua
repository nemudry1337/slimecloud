-- Slime Browser for SlimeOS (Slime Bridge)
-- Usage: SlimeBrowser [screen]   ("screen" = ignore attached monitors)
local BRIDGE = "http://172.20.10.4:5000"
local TOKEN = "0bKBf_g-ODuS50s493p1UmdOManovHX4"

local args = { ... }

-- SlimeOS stops programs after 200000 instructions. Drawing frames needs more,
-- and this program waits for events all the time, so the limit is removed.
if debug and debug.sethook then pcall(debug.sethook) end

local computer = term.current()
local monitor = args[1] ~= "screen" and peripheral.find("monitor") or nil
local screen = monitor or computer
if monitor then monitor.setTextScale(0.5) end

local function restorePalette()
    for i = 0, 15 do
        local c = 2 ^ i
        screen.setPaletteColour(c, term.nativePaletteColour(c))
    end
end

local ZOOMS = { 360, 440, 512, 640, 800, 1024, 1366 }
local zoom = 3
local drawn, drawnPal = {}, nil -- what is on the screen now
local W, H                -- size of the screen with the picture
local speaker = peripheral.find("speaker")
local audioPending        -- sound request in flight
local sounds, playing = {}, false -- chunks waiting for the speaker
local PREBUFFER = 3       -- chunks of 0.34 s collected before playing
local nextAudio = 0
local address, status = "", ""
local full = true         -- ask for a whole frame even if nothing changed
local queue = {}          -- actions waiting to be sent
local pending             -- the request in flight
local seq, nextFrame, nextList, timer = 0, 0, 0, nil

-- with a monitor the computer always shows the menu; without one, F1 switches
local menu = monitor ~= nil
local title, items, shown = "", {}, {}
local filter, selected, first = "", 1, 1
local input               -- { prompt, text, done } while something is typed
local quit = false

local function pictureVisible() return monitor ~= nil or not menu end

local BUTTONS = {
    { "Addr" }, { "Find" }, { "Back" }, { "Up" }, { "Down" }, { "Play" }, { "X" },
}

local function line(y, text, fg, bg)
    local w = computer.getSize()
    computer.setCursorPos(1, y)
    computer.setTextColor(fg or colors.black)
    computer.setBackgroundColor(bg or colors.white)
    computer.write((text .. string.rep(" ", w)):sub(1, w))
end

local function applyFilter()
    shown = {}
    local f = filter:lower()
    for i, item in ipairs(items) do
        if f == "" or item.label:lower():find(f, 1, true) then shown[#shown + 1] = i end
    end
    selected = math.max(1, math.min(selected, #shown))
end

local function drawMenu()
    if not menu then return end
    local w, h = computer.getSize()
    line(1, " " .. (title ~= "" and title or "SLIME BROWSER"), colors.white, colors.blue)
    line(2, "", colors.black, colors.lightGray)
    local x = 1
    for _, b in ipairs(BUTTONS) do
        local label = "[" .. b[1] .. "]"
        computer.setCursorPos(x, 2)
        computer.write(label)
        b.from, b.to = x, x + #label - 1
        x = x + #label
    end
    local rows = h - 3
    if selected < first then first = selected end
    if selected >= first + rows then first = selected - rows + 1 end
    first = math.max(1, math.min(first, math.max(1, #shown - rows + 1)))
    local marks = { L = "> ", B = "* ", I = "_ " }
    for row = 1, rows do
        local n = first + row - 1
        local item = items[shown[n]]
        local text = item and (marks[item.kind] .. item.label) or ""
        if n == selected and item then line(row + 2, text, colors.white, colors.gray)
        else line(row + 2, text, item and item.kind == "I" and colors.blue or colors.black) end
    end
    if input then
        local text = input.prompt .. ": " .. input.text .. "_"
        line(h, text:sub(-w), colors.black, colors.yellow)
    else
        local help = status ~= "" and status
            or (filter ~= "" and ("Filter: " .. filter))
            or "Arrows+Enter or click. Type to filter. F5 reload"
        line(h, help, colors.white, colors.gray)
    end
end

local function bar()
    if not pictureVisible() then return end
    screen.setCursorPos(1, 1)
    screen.setBackgroundColor(colors.white)
    screen.setTextColor(colors.black)
    local text = status ~= "" and status or address
    local room = math.max(0, W - 20)
    screen.write(("[X] [<] [-] [+] [M] " .. text:sub(1, room) .. string.rep(" ", room)):sub(1, W))
end

local function redraw()
    bar()
    drawMenu()
end

local function layout()
    W, H = screen.getSize()
    if pictureVisible() then
        screen.setBackgroundColor(colors.black)
        screen.clear()
    end
    full, nextFrame = true, 0
    drawn, drawnPal = {}, nil
    redraw()
end

local function setMenu(on)
    if monitor then return end
    menu = on
    if on then restorePalette() nextList = 0 end
    layout()
end

local function draw(data)
    local nextLine = data:gmatch("[^\n]+")
    local pal = nextLine()
    if not pal or #pal ~= 96 then return false end
    if pal ~= drawnPal then
        for i = 0, 15 do
            screen.setPaletteColour(2 ^ i, tonumber(pal:sub(i * 6 + 1, i * 6 + 6), 16))
        end
        drawnPal = pal
    end
    for y = 2, H do
        local chars, front, back = nextLine(), nextLine(), nextLine()
        if not back or #chars ~= W or #front ~= W or #back ~= W then return false end
        local row = chars .. front .. back
        if drawn[y] ~= row then -- only changed rows are redrawn
            screen.setCursorPos(1, y)
            screen.blit(chars, front, back)
            drawn[y] = row
        end
    end
    return true
end

local function readList(data)
    local newTitle, list = nil, {}
    for text in (data .. "\n"):gmatch("(.-)\n") do
        if not newTitle then newTitle = text
        else list[#list + 1] = { kind = text:sub(1, 1), label = text:sub(2), id = #list } end
    end
    title, items = newTitle or "", list
    applyFilter()
end

local function push(a)
    if address ~= "" then queue[#queue + 1] = a end
end

local function ask(prompt, done)
    if not menu then setMenu(true) end
    input = { prompt = prompt, text = "", done = done }
    drawMenu()
end

local function askAddress()
    ask("Address", function(url)
        if not url:match("^https?://") then url = "https://" .. url end
        address, filter, selected = url, "", 1
        queue = { { type = "open", url = url } }
        sounds, playing = {}, false
        if speaker then speaker.stop() end
        setMenu(false)
    end)
end

local function askSearch()
    if address == "" then return askAddress() end
    ask("Search", function(text)
        filter, selected = "", 1
        push({ type = "search", text = text })
    end)
end

local function activate()
    local item = items[shown[selected]]
    if not item then return end
    if item.kind == "I" then
        ask("Text", function(text) push({ type = "fill", id = item.id, text = text }) end)
    else
        push({ type = "pick", id = item.id })
        filter, selected = "", 1
        setMenu(false)
    end
end

local function send(kind, path, body, wait)
    seq = seq + 1
    local url = BRIDGE .. path .. (path:find("?", 1, true) and "&" or "?") .. "n=" .. os.epoch("utc") .. "-" .. seq
    local headers = { Authorization = "Bearer " .. TOKEN }
    if body then headers["Content-Type"] = "application/json" end
    pending = { url = url, kind = kind, deadline = os.clock() + wait }
    http.request({ url = url, body = body and textutils.serializeJSON(body),
        headers = headers, binary = true })
end

local function play()
    if not playing then
        if #sounds < PREBUFFER then return end
        playing = true
    end
    while sounds[1] and speaker.playAudio(sounds[1]) do table.remove(sounds, 1) end
end

local SIGNED = {}
for i = 0, 255 do SIGNED[i] = i > 127 and i - 256 or i end

local function gotSound(data)
    if #data == 0 then
        -- the video stopped: play what is left
        if #sounds > 0 then playing = true play() end
        return
    end
    local samples = {}
    for i = 1, #data, 4096 do
        local part = { data:byte(i, math.min(i + 4095, #data)) }
        for j = 1, #part do samples[i + j - 1] = SIGNED[part[j]] end
    end
    sounds[#sounds + 1] = samples
    play()
end

local function pump()
    if audioPending and os.clock() > audioPending.deadline then audioPending = nil end
    if speaker and address ~= "" and not audioPending and #sounds < PREBUFFER + 2 and os.clock() >= nextAudio then
        seq = seq + 1
        local url = BRIDGE .. "/audio?n=" .. os.epoch("utc") .. "-" .. seq
        audioPending = { url = url, deadline = os.clock() + 10 }
        http.request({ url = url, binary = true,
            headers = { Authorization = "Bearer " .. TOKEN } })
    end
    if pending and os.clock() > pending.deadline then
        pending, status, full = nil, "Bridge timeout", true
        nextFrame = os.clock() + 2
        redraw()
    end
    if pending or address == "" then return end
    local a = table.remove(queue, 1)
    if a then
        status = "Working..." redraw()
        send("act", a.type == "open" and "/open" or "/act", a, 60)
    elseif menu and os.clock() >= nextList then
        send("list", "/elements", nil, 20)
    elseif pictureVisible() and os.clock() >= nextFrame then
        send("frame", "/frame?w=" .. W .. "&h=" .. (H - 1) .. "&vw=" .. ZOOMS[zoom] .. (full and "&full=1" or ""), nil, 20)
    end
end

local function pageScroll(dir)
    push({ type = "scroll", dir = dir })
end

local function button(name)
    if name == "Addr" then askAddress()
    elseif name == "Find" then askSearch()
    elseif name == "Back" then push({ type = "back" })
    elseif name == "Up" then pageScroll(-1)
    elseif name == "Down" then pageScroll(1)
    elseif name == "Play" then push({ type = "play" })
    else quit = true end
end

-- a click or touch on the picture
local function pictureClick(x, y)
    if y == 1 then
        if x <= 3 then quit = true
        elseif x >= 5 and x <= 7 then push({ type = "back" })
        elseif x >= 9 and x <= 11 then zoom = math.min(#ZOOMS, zoom + 1) nextFrame = 0
        elseif x >= 13 and x <= 15 then zoom = math.max(1, zoom - 1) nextFrame = 0
        elseif x >= 17 and x <= 19 and not monitor then setMenu(true)
        else askAddress() end
    else
        push({ type = "click", x = (x - 0.5) / W, y = (y - 1.5) / (H - 1) })
    end
end

local function menuClick(x, y)
    if y == 2 then
        for _, b in ipairs(BUTTONS) do
            if x >= b.from and x <= b.to then return button(b[1]) end
        end
    else
        local n = first + y - 3
        local _, h = computer.getSize()
        if y > 2 and y < h and shown[n] then selected = n drawMenu() activate() end
    end
end

local function typed(text)
    if input then input.text = input.text .. text
    elseif menu then filter = filter .. text selected = 1 applyFilter()
    else
        local last = queue[#queue]
        if last and last.type == "text" then last.text = last.text .. text
        else push({ type = "text", text = text }) end
        return
    end
    drawMenu()
end

local KEYS = {
    [keys.enter] = "Enter", [keys.backspace] = "Backspace", [keys.tab] = "Tab",
    [keys.up] = "ArrowUp", [keys.down] = "ArrowDown",
    [keys.left] = "ArrowLeft", [keys.right] = "ArrowRight",
    [keys.pageUp] = "PageUp", [keys.pageDown] = "PageDown",
}

local function key(k)
    local name = KEYS[k]
    if input then
        if name == "Enter" then
            local done, text = input.done, input.text
            input = nil
            if text ~= "" then done(text) end
        elseif name == "Backspace" then input.text = input.text:sub(1, -2)
        elseif name == "Tab" then input = nil end
        drawMenu()
    elseif k == keys.f1 then setMenu(not menu)
    elseif not menu then
        if name then push({ type = "key", key = name }) end
    else
        if name == "ArrowUp" then selected = math.max(1, selected - 1)
        elseif name == "ArrowDown" then selected = math.min(math.max(1, #shown), selected + 1)
        elseif name == "PageUp" then pageScroll(-1)
        elseif name == "PageDown" then pageScroll(1)
        elseif name == "ArrowLeft" then push({ type = "back" })
        elseif name == "Enter" then activate()
        elseif name == "Backspace" then filter = filter:sub(1, -2) applyFilter()
        elseif k == keys.f5 then nextList = 0 end
        drawMenu()
    end
end

local function response(e)
    local data = e[3].readAll() or ""
    e[3].close()
    local kind = pending.kind
    pending, status = nil, ""
    if kind == "act" then
        nextFrame = os.clock() + 0.05
        nextList = os.clock() + 1.5 -- give the page time to change
        redraw()
    elseif kind == "list" then
        readList(data)
        nextList = os.clock() + 4
        drawMenu()
    elseif data == "same" then
        nextFrame = os.clock() + 0.1
    elseif pictureVisible() then
        -- ask for the next frame first, then draw while it is being made
        full, nextFrame = false, 0
        pump()
        if not draw(data) then status, full = "Bad frame: update bridge.py", true end
        bar()
    end
end

local function main()
    if not http then error("HTTP is disabled in CC:Tweaked settings", 0) end
    restorePalette()
    menu = true
    layout()
    askAddress()
    timer = os.startTimer(0.1)
    while not quit do
        pump()
        local e = { os.pullEventRaw() }
        local ev = e[1]
        if ev == "terminate" then break
        elseif ev == "timer" and e[2] == timer then
            timer = os.startTimer(0.1)
        elseif ev == "term_resize" or ev == "monitor_resize" then
            -- also sent after the F12 menu, which may have swallowed our timer
            pending = nil
            layout()
            timer = os.startTimer(0.1)
        elseif ev == "http_success" and audioPending and e[2] == audioPending.url then
            local data = e[3].readAll() or ""
            e[3].close()
            audioPending = nil
            nextAudio = 0
            gotSound(data)
        elseif ev == "http_failure" and audioPending and e[2] == audioPending.url then
            if e[4] then e[4].close() end
            audioPending, nextAudio = nil, os.clock() + 2
        elseif ev == "speaker_audio_empty" then
            if speaker then
                -- ran dry: collect a reserve again before going on
                if #sounds == 0 then playing = false else play() end
            end
        elseif ev == "http_success" and pending and e[2] == pending.url then
            response(e)
        elseif ev == "http_failure" and pending and e[2] == pending.url then
            status = "Error: " .. tostring(e[3])
            if e[4] then status = "Error: " .. (e[4].readAll() or "") e[4].close() end
            pending, full = nil, true
            nextFrame, nextList = os.clock() + 2, os.clock() + 2
            redraw()
        elseif ev == "mouse_click" then
            if menu and not monitor or (monitor and not input) then menuClick(e[3], e[4])
            elseif not menu then pictureClick(e[3], e[4]) end
        elseif ev == "monitor_touch" and monitor then
            pictureClick(e[3], e[4])
        elseif ev == "mouse_scroll" then
            if menu then
                selected = math.max(1, math.min(math.max(1, #shown), selected + e[2]))
                drawMenu()
            else pageScroll(e[2]) end
        elseif ev == "char" or ev == "paste" then typed(e[2])
        elseif ev == "key" then key(e[2])
        end
    end
end

local ok, err = pcall(main)
if speaker then speaker.stop() end
restorePalette()
for _, t in ipairs({ screen, computer }) do
    t.setBackgroundColor(colors.black)
    t.setTextColor(colors.white)
    t.clear()
    t.setCursorPos(1, 1)
end
if not ok then error(err, 0) end
