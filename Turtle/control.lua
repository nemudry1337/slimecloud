-- Turtle Control Center
-- Friendly, responsive English interface for CC:Tweaked.
-- Network protocol and command names are kept compatible with turtle.lua.

local PROTOCOL = "TURTLE_OS"
local modem = peripheral.find("modem")
if not modem then error("Wireless modem not found. Attach a modem and restart the controller.") end
rednet.open(peripheral.getName(modem))

local turtles = {}
local selected = nil
local W, H = term.getSize()

-- PixelBox Lite adds a high-resolution 2x3 pixel canvas behind the text UI.
-- The text interface remains usable if the library is missing or fails to load.
local pixelBox = nil
local pixelBoxError = nil

do
    local ok, api = pcall(require, "pixelbox_lite")
    if ok and type(api) == "table" and type(api.new) == "function" then
        local boxOk, box = pcall(function()
            return api.new(term.current(), colors.black)
        end)
        if boxOk then
            pixelBox = box
        else
            pixelBoxError = tostring(box)
        end
    else
        pixelBoxError = tostring(api or "pixelbox_lite.lua not found")
    end
end

local C = {
    bg = colors.black,
    header = colors.blue,
    panel = colors.gray,
    panelDark = colors.black,
    accent = colors.cyan,
    accent2 = colors.blue,
    text = colors.white,
    muted = colors.lightGray,
    good = colors.lime,
    bad = colors.red,
    warn = colors.orange,
    gold = colors.yellow,
    border = colors.blue
}

-- UTF-8 helpers: count visible characters when clipping text to terminal width.
local function uLen(value)
    value = tostring(value or "")
    local count = 0
    for i = 1, #value do
        local byte = value:byte(i)
        if byte < 128 or byte >= 192 then count = count + 1 end
    end
    return count
end

local function uSub(value, first, amount)
    value = tostring(value or "")
    first = math.max(1, first or 1)
    local last = amount and (first + amount - 1) or math.huge
    local charIndex, startByte, endByte = 0, nil, nil
    for i = 1, #value do
        local byte = value:byte(i)
        if byte < 128 or byte >= 192 then
            charIndex = charIndex + 1
            if charIndex == first then startByte = i end
            if charIndex == last + 1 then endByte = i - 1 break end
        end
    end
    if not startByte then return "" end
    return value:sub(startByte, endByte or #value)
end

local function refreshSize()
    local width, height = term.getSize()
    W = math.max(1, width or 1)
    H = math.max(1, height or 1)

    if pixelBox and (pixelBox.term_width ~= W or pixelBox.term_height ~= H) then
        local ok, err = pcall(pixelBox.resize, pixelBox, W, H, colors.black)
        if not ok then
            pixelBoxError = tostring(err)
            pixelBox = nil
        end
    end
end

local function contentTop()
    if H >= 10 then return 6 end
    if H >= 7 then return 5 end
    return math.max(2, H - 2)
end

local function set(x, y, value, fg, bg)
    if y < 1 or y > H then return end
    value = tostring(value or "")
    if x < 1 then
        value = uSub(value, 2 - x)
        x = 1
    end
    if x > W then return end
    local available = W - x + 1
    if uLen(value) > available then value = uSub(value, 1, available) end
    term.setCursorPos(x, y)
    if fg then term.setTextColor(fg) end
    if bg then term.setBackgroundColor(bg) end
    term.write(value)
end

local function fillLine(y, bg, x, width)
    if y < 1 or y > H then return end
    x = x or 1
    width = width or (W - x + 1)
    if x > W or width <= 0 then return end
    width = math.min(width, W - x + 1)
    term.setCursorPos(x, y)
    term.setBackgroundColor(bg or C.bg)
    term.setTextColor(C.text)
    term.write(string.rep(" ", width))
end

local function center(y, value, fg, bg)
    value = tostring(value or "")
    if uLen(value) > W then
        set(1, y, uSub(value, 1, W), fg, bg)
    else
        set(math.floor((W - uLen(value)) / 2) + 1, y, value, fg, bg)
    end
end

local function drawPixelBackdrop()
    if not pixelBox then return false end

    pixelBox:clear(colors.black)
    local pw, ph = pixelBox.width, pixelBox.height
    if pw < 2 or ph < 3 then
        pixelBox:render()
        return true
    end

    -- A quiet midnight-blue glow keeps the text readable while giving the
    -- dashboard depth. The wave and small signal marks are drawn in pixels.
    for y = 1, ph do
        local ny = y / ph
        local wave = ph * 0.69 + math.sin(y * 0.015) * ph * 0.025
        for x = 1, pw do
            local nx = x / pw
            local dx = (nx - 0.79) / 0.42
            local dy = (ny - 0.38) / 0.68
            local glow = dx * dx + dy * dy
            local color = colors.black

            if glow < 0.13 then
                color = colors.purple
            elseif glow < 0.44 then
                color = colors.blue
            end

            if y > wave and y < wave + ph * 0.075 then
                color = colors.blue
                if math.abs(y - wave) < 1.2 and (x % 17) < 4 then
                    color = colors.cyan
                end
            end

            -- A slim status rail on the left and dim scan marks on the right.
            if x <= 2 then
                color = (y % 27 <= 3) and colors.cyan or colors.blue
            elseif x >= pw - 1 and (y % 18 <= 2) then
                color = colors.blue
            elseif x > pw * 0.72 and ((x * 13 + y * 7) % 181 == 0) then
                color = colors.lightBlue
            end

            pixelBox.canvas[y][x] = color
        end
    end

    -- A small pixel-art mining turtle in the lower-right corner.
    -- It is decorative only and never obscures the keyboard controls.
    local ox, oy = math.max(3, pw - 23), math.max(4, ph - 17)
    local function rect(x, y, w, h, color)
        for py = y, y + h - 1 do
            if py >= 1 and py <= ph then
                for px = x, x + w - 1 do
                    if px >= 1 and px <= pw then
                        pixelBox.canvas[py][px] = color
                    end
                end
            end
        end
    end

    rect(ox + 5, oy + 4, 10, 6, colors.green)
    rect(ox + 7, oy + 2, 6, 2, colors.lime)
    rect(ox + 14, oy + 5, 4, 4, colors.lime)
    rect(ox + 15, oy + 6, 1, 1, colors.black)
    rect(ox + 6, oy + 10, 2, 2, colors.gray)
    rect(ox + 13, oy + 10, 2, 2, colors.gray)
    rect(ox + 2, oy + 6, 3, 2, colors.blue)
    rect(ox + 1, oy + 5, 1, 4, colors.cyan)

    pixelBox:render()
    return true
end

local function clear()
    if not drawPixelBackdrop() then
        term.setBackgroundColor(C.bg)
        term.clear()
    end
    term.setBackgroundColor(C.bg)
    term.setTextColor(C.text)
    term.setCursorPos(1, 1)
end

local function header(title, subtitle)
    refreshSize()
    clear()
    fillLine(1, C.header)
    set(2, 1, "TURTLE CONTROL CENTER", colors.white, C.header)
    if W >= 35 then
        set(math.max(2, W - 17), 1, "AUTO MINER  /  v2.1", colors.white, C.header)
    end

    if H >= 2 then center(2, title or "", C.accent, C.bg) end
    if subtitle and H >= 3 then center(3, subtitle, C.muted, C.bg) end
    if H >= 4 then set(1, 4, string.rep("-", W), C.accent2, C.bg) end
end

local function footer(message)
    if H < 1 then return end
    fillLine(H, C.panel)
    center(H, message or "TURTLE CONTROL CENTER", C.text, C.panel)
end

local function promptLine(y, label)
    y = math.max(1, math.min(H, y))
    fillLine(y, C.panel)
    set(2, y, label, C.accent, C.panel)
    local x = math.min(W, math.max(1, 2 + uLen(label) + 1))
    term.setCursorPos(x, y)
    term.setTextColor(C.text)
    term.setBackgroundColor(C.panelDark)
    return x, y
end

local function drawPanel(x, y, width, height, accent)
    if width < 4 or height < 2 or y > H or x > W then return end
    width = math.min(width, W - x + 1)
    height = math.min(height, H - y + 1)
    if width < 4 or height < 2 then return end
    local border = accent or C.border
    fillLine(y, C.panel, x, width)
    set(x, y, "+", border, C.panel)
    set(x + width - 1, y, "+", border, C.panel)
    if width > 2 then set(x + 1, y, string.rep("-", width - 2), border, C.panel) end
    for row = y + 1, y + height - 1 do
        fillLine(row, C.panel, x, width)
        set(x, row, "|", border, C.panel)
        set(x + width - 1, row, "|", border, C.panel)
    end
    if height >= 3 then
        fillLine(y + height - 1, C.panel, x, width)
        set(x, y + height - 1, "+", border, C.panel)
        set(x + width - 1, y + height - 1, "+", border, C.panel)
        if width > 2 then set(x + 1, y + height - 1, string.rep("-", width - 2), border, C.panel) end
    end
end

local function readResponsive(drawScreen)
    local value = ""
    local cursor = 0

    local function render()
        local x, y = drawScreen()
        refreshSize()
        x = math.max(1, math.min(W, x or 1))
        y = math.max(1, math.min(H, y or H))
        local visibleWidth = math.max(1, W - x + 1)
        -- Numeric IDs and menu shortcuts are ASCII; byte and cell counts match.
        local first = math.max(1, cursor - visibleWidth + 1)
        local shown = value:sub(first, first + visibleWidth - 1)
        term.setCursorPos(x, y)
        term.setTextColor(C.text)
        term.setBackgroundColor(C.panelDark)
        term.write(string.rep(" ", visibleWidth))
        term.setCursorPos(x, y)
        term.write(shown)
        local cursorX = x + cursor - first
        term.setCursorPos(math.max(x, math.min(W, cursorX)), y)
    end

    render()
    while true do
        local event, a = os.pullEvent()
        if event == "char" then
            value = value:sub(1, cursor) .. a .. value:sub(cursor + 1)
            cursor = cursor + #a
            render()
        elseif event == "paste" then
            value = value:sub(1, cursor) .. a .. value:sub(cursor + 1)
            cursor = cursor + #a
            render()
        elseif event == "key" then
            if a == keys.enter then
                return value
            elseif a == keys.backspace and cursor > 0 then
                value = value:sub(1, cursor - 1) .. value:sub(cursor + 1)
                cursor = cursor - 1
                render()
            elseif a == keys.delete and cursor < #value then
                value = value:sub(1, cursor) .. value:sub(cursor + 2)
                render()
            elseif a == keys.left then
                cursor = math.max(0, cursor - 1)
                render()
            elseif a == keys.right then
                cursor = math.min(#value, cursor + 1)
                render()
            elseif a == keys.home then
                cursor = 0
                render()
            elseif a == keys["end"] then
                cursor = #value
                render()
            end
        elseif event == "term_resize" or event == "monitor_resize" then
            render()
        end
    end
end

local function waitKeyResponsive(drawScreen)
    drawScreen()
    while true do
        local event, key = os.pullEvent()
        if event == "key" then return key end
        if event == "term_resize" or event == "monitor_resize" then drawScreen() end
    end
end

local function send(id, command, data)
    rednet.send(id, { command = command, data = data }, PROTOCOL)
end

local function receiveReports(timeout)
    local timer = os.startTimer(timeout)
    while true do
        local event, a, b = os.pullEvent()
        if event == "rednet_message" then
            local id, msg = a, b
            if type(msg) == "table" and msg.kind == "REPORT" then
                msg.lastSeen = os.clock()
                msg.online = true
                turtles[id] = msg
            end
        elseif event == "timer" and a == timer then
            return
        end
    end
end

local function scan()
    for _, info in pairs(turtles) do info.online = false end
    rednet.broadcast({ command = "PING" }, PROTOCOL)
    receiveReports(2)
end

local function sortedIds(onlineOnly)
    local ids = {}
    for id, info in pairs(turtles) do
        if not onlineOnly or info.online then ids[#ids + 1] = id end
    end
    table.sort(ids, function(a, b) return tostring(a) < tostring(b) end)
    return ids
end

local function onlineCount()
    local count = 0
    for _, info in pairs(turtles) do if info.online then count = count + 1 end end
    return count
end

local STATUS_TEXT = {
    ["ONLINE"] = "Ready",
    ["WORKING"] = "Working",
    ["RETURNING"] = "Returning Home",
    ["RETURNING TO WORK"] = "Returning to Mine",
    ["NEEDS FUEL"] = "Needs Fuel",
    ["STOPPED"] = "Stopped",
    ["STOPPING"] = "Stopping",
    ["BLOCKED"] = "Path Blocked",
    ["RETURN BLOCKED"] = "Return Path Blocked",
    ["CHEST FULL OR MISSING"] = "Check Home Chest",
    ["HOME CHEST MISSING"] = "Home Chest Missing",
    ["DONE"] = "Task Complete",
    ["PAUSED - INVENTORY"] = "Inventory Full",
}

local function friendlyStatus(value)
    value = tostring(value or "UNKNOWN")
    return STATUS_TEXT[value] or value
end

local function friendlyTask(value)
    value = tostring(value or "Waiting for command")
    if value == "Idle" then return "Waiting for command" end
    if value == "Returning to home chest" then return "Returning to Home Chest" end
    if value == "Re-entering the mined tunnel" then return "Resuming Mining Route" end
    if value == "Mining complete" then return "Mining complete" end
    if value == "Mining resumed after unloading" then return "Resuming after unloading" end
    if value == "Mining resumed after refueling" then return "Resuming after refueling" end
    if value == "Stopped by controller" then return "Stopped by controller" end
    if value == "Inventory full" then return "Inventory Full" end
    if value == "Home chest missing" then return "Home chest not found behind turtle" end
    if value == "Home chest full; some items remain" then return "Home chest is full; some items remain" end
    local current, total = value:match("Mining (%d+)%/(%d+) blocks")
    if current and total then return "Mined " .. current .. " of " .. total .. " blocks" end
    if value == "Auto mining: ores" then return "Auto mining: ore-focused" end
    if value == "Auto mining: all blocks" then return "Auto mining: all blocks" end
    if value == "Digging tunnel" then return "Digging tunnel" end
    if value == "Mining forward" then return "Mining forward" end
    return value
end

local function drawBar(x, y, width, value, maximum, color, background)
    if width < 3 or y < 1 or y > H then return end
    local ratio = 0
    if tonumber(maximum) and maximum > 0 then
        ratio = math.max(0, math.min(1, (tonumber(value) or 0) / maximum))
    end
    local filled = math.floor(width * ratio + 0.5)
    set(x, y, string.rep("#", filled), color or C.good, background or C.panel)
    if filled < width then set(x + filled, y, string.rep("-", width - filled), C.muted, background or C.panel) end
end

local function drawDeviceCard(y, id, info, compact)
    local name = tostring(info.name or "Mining Turtle")
    local status = info.online and friendlyStatus(info.status or "ONLINE") or "Offline"
    local statusColor = not info.online and C.bad or C.good
    if info.status == "NEEDS FUEL" or info.status == "BLOCKED" or info.status == "HOME CHEST MISSING"
        or info.status == "CHEST FULL OR MISSING" or info.status == "RETURN BLOCKED" then
        statusColor = C.warn
    elseif info.status == "WORKING" or info.status == "RETURNING" or info.status == "RETURNING TO WORK" then
        statusColor = C.accent
    end

    if compact then
        fillLine(y, C.panel, 2, math.max(1, W - 2))
        set(3, y, "#" .. tostring(id) .. "  " .. name, C.text, C.panel)
        set(3, y + 1, status .. "  |  Fuel: " .. tostring(info.fuel or "?") ..
            "  |  Slots: " .. tostring(info.usedSlots or 0) .. "/16", statusColor, C.bg)
        return 2
    end

    local panelWidth = math.max(4, W - 2)
    drawPanel(2, y, panelWidth, 6, statusColor)
    local statusX = math.max(5, W - uLen(status) - 3)
    local title = "TURTLE #" .. tostring(id) .. "  " .. name
    set(4, y + 1, uSub(title, 1, math.max(1, statusX - 5)), C.text, C.panel)
    set(statusX, y + 1, status, statusColor, C.panel)
    set(4, y + 2, "Task: " .. friendlyTask(info.task), C.muted, C.panel)
    set(4, y + 3, "Fuel: " .. tostring(info.fuel or "?") ..
        "   Items: " .. tostring(info.itemCount or 0) ..
        "   Slots: " .. tostring(info.usedSlots or 0) .. "/16", C.gold, C.panel)
    set(4, y + 4, "Inventory", C.muted, C.panel)
    local barWidth = math.max(3, math.min(12, W - 33))
    drawBar(15, y + 4, barWidth, info.usedSlots or 0, 16, statusColor, C.panel)
    local extra = "Distance: " .. tostring(info.distanceFromHome or 0)
    if W >= 54 then extra = extra .. "  |  Runs: " .. tostring(info.homeTrips or 0) end
    set(math.max(17 + barWidth, W - uLen(extra) - 3), y + 4, extra, C.muted, C.panel)
    return 6
end

local function scanScreen()
    header("DISCOVER TURTLES", "Looking for turtles on the wireless network...")
    center(math.min(H - 2, contentTop() + 1), "This should only take a moment", C.muted, C.bg)
    footer("Scanning network...")
    scan()
    local count = onlineCount()
    header("SCAN COMPLETE", "Network scan results")
    if count > 0 then
        center(math.min(H - 3, contentTop() + 1), "Turtles found: " .. count, C.good, C.bg)
        center(math.min(H - 3, contentTop() + 3), "Open Device List to inspect each turtle", C.muted, C.bg)
    else
        center(math.min(H - 3, contentTop() + 1), "No turtles found", C.warn, C.bg)
        center(math.min(H - 3, contentTop() + 3), "Check both modems and start turtle.lua on the turtle", C.muted, C.bg)
    end
    footer("Press any key to continue")
    waitKeyResponsive(function()
        header("SCAN COMPLETE", "Network scan results")
        if count > 0 then
            center(math.min(H - 3, contentTop() + 1), "Turtles found: " .. count, C.good, C.bg)
        else
            center(math.min(H - 3, contentTop() + 1), "No turtles found", C.warn, C.bg)
            center(math.min(H - 3, contentTop() + 3), "Check both modems and run turtle.lua", C.muted, C.bg)
        end
        footer("Press any key to continue")
    end)
end

local function deviceList()
    scan()
    local ids = sortedIds(false)
    local page = 1

    local function draw()
        header("DEVICE LIST", "Status, fuel level and inventory space")
        local top = contentTop()
        local compact = H < 16 or W < 38
        local cardHeight = compact and 2 or 6
        local promptY = math.max(top + 1, H - 2)
        local usable = math.max(1, promptY - top)
        local perPage = math.max(1, math.floor(usable / (cardHeight + 1)))
        local pages = math.max(1, math.ceil(#ids / perPage))
        page = math.max(1, math.min(pages, page))
        local first = (page - 1) * perPage + 1
        local last = math.min(#ids, first + perPage - 1)
        if #ids == 0 then
            center(math.min(H - 2, top + 1), "No devices discovered yet", C.warn, C.bg)
            center(math.min(H - 2, top + 3), "Check that a modem is attached to both computers", C.muted, C.bg)
        else
            local y = top
            for i = first, last do
                drawDeviceCard(y, ids[i], turtles[ids[i]], compact)
                y = y + cardHeight + 1
            end
            if pages > 1 then set(3, math.max(top, promptY - 1), "Page " .. page .. " of " .. pages, C.muted, C.bg) end
        end
        footer("N/P: change page   |   Q: back")
        return promptLine(promptY, "Select turtle ID: ")
    end

    while true do
        local answer = readResponsive(draw)
        if answer == "q" or answer == "Q" or answer == "" then return end
        if answer == "n" or answer == "N" then page = page + 1
        elseif answer == "p" or answer == "P" then page = math.max(1, page - 1)
        else
            -- A number selects a device for subsequent actions.
            local id = tonumber(answer)
            if id and turtles[id] then
                selected = id
                header("TURTLE SELECTED", "This turtle will receive your next commands")
                center(math.min(H - 2, contentTop() + 1), "Selected turtle #" .. tostring(id), C.good, C.bg)
                footer("Press any key")
                waitKeyResponsive(function()
                    header("TURTLE SELECTED", "This turtle will receive your next commands")
                    center(math.min(H - 2, contentTop() + 1), "Selected turtle #" .. tostring(id), C.good, C.bg)
                    footer("Press any key")
                end)
                return
            end
        end
    end
end

local function choose()
    scan()
    local ids = sortedIds(true)
    if #ids == 0 then
        header("SELECT A TURTLE", "No turtles online")
        center(math.min(H - 2, contentTop() + 1), "Connect and start a mining turtle first", C.warn, C.bg)
        center(math.min(H - 2, contentTop() + 3), "The turtle must be running turtle.lua", C.muted, C.bg)
        footer("Press any key to go back")
        waitKeyResponsive(function()
            header("SELECT A TURTLE", "No turtles online")
            center(math.min(H - 2, contentTop() + 1), "No turtles found", C.warn, C.bg)
            footer("Press any key to go back")
        end)
        return false
    end

    local page = 1
    local function draw()
        header("SELECT A TURTLE", "Enter the ID of the turtle you want to control")
        local top = contentTop()
        local promptY = math.max(top + 1, H - 2)
        local perPage = math.max(1, promptY - top - 1)
        local pages = math.max(1, math.ceil(#ids / perPage))
        page = math.max(1, math.min(pages, page))
        local first = (page - 1) * perPage + 1
        local last = math.min(#ids, first + perPage - 1)
        for i = first, last do
            local id = ids[i]
            local info = turtles[id]
            local y = top + i - first
            set(3, y, "[" .. tostring(id) .. "] " .. tostring(info.name or "Mining Turtle"), C.text, C.bg)
            set(math.max(3, W - uLen("ONLINE") - 2), y, "ONLINE", C.good, C.bg)
        end
        if pages > 1 then set(3, promptY - 1, "Page " .. page .. "/" .. pages .. " (N/P)", C.muted, C.bg) end
        footer("Enter ID to select   |   N/P: pages")
        return promptLine(promptY, "Turtle ID: ")
    end

    while true do
        local input = readResponsive(draw)
        if input == "n" or input == "N" then
            page = page + 1
        elseif input == "p" or input == "P" then
            page = math.max(1, page - 1)
        else
            local id = tonumber(input)
            if id and turtles[id] and turtles[id].online then
                selected = id
                return true
            end
            header("TURTLE NOT FOUND", "Check the ID and try again")
            center(math.min(H - 2, contentTop() + 1), "This turtle is currently offline", C.warn, C.bg)
            footer("Press any key")
            waitKeyResponsive(function()
                header("TURTLE NOT FOUND", "Check the ID and try again")
                center(math.min(H - 2, contentTop() + 1), "This turtle is currently offline", C.warn, C.bg)
                footer("Press any key")
            end)
            return false
        end
    end
end

local function askAmount(prompt)
    local function draw()
        header("TASK SETUP", "Choose how many blocks the turtle should travel")
        local y = math.max(contentTop(), math.floor((H + contentTop()) / 2) - 1)
        set(3, y, prompt, C.text, C.bg)
        return promptLine(math.min(H - 1, y + 2), "Amount: ")
    end

    local amount = tonumber(readResponsive(draw))
    if not amount or amount < 1 or amount > 10000 or amount % 1 ~= 0 then
        header("INVALID VALUE", "Enter a whole number between 1 and 10,000")
        center(math.min(H - 2, contentTop() + 2), "No task was sent", C.warn, C.bg)
        footer("Press any key")
        waitKeyResponsive(function()
            header("INVALID VALUE", "Enter a whole number between 1 and 10,000")
            center(math.min(H - 2, contentTop() + 2), "No task was sent", C.warn, C.bg)
            footer("Press any key")
        end)
        return nil
    end
    return amount
end

local function confirm(title, explanation)
    local function draw()
        header(title, "Please review this action")
        local y = math.max(contentTop(), math.floor((H + contentTop()) / 2) - 1)
        center(y, explanation, C.warn, C.bg)
        center(math.min(H - 2, y + 2), "Y: confirm    |    N: cancel", C.text, C.bg)
        footer("This action will not run until you confirm it")
        return promptLine(H - 1, "Choose: ")
    end
    local answer = readResponsive(draw)
    return answer == "y" or answer == "Y"
end

local function showSent(title, detail, note)
    header(title, "Command sent to turtle #" .. tostring(selected))
    center(math.min(H - 2, contentTop() + 1), detail, C.good, C.bg)
    if note and H >= 10 then center(math.min(H - 2, contentTop() + 3), note, C.muted, C.bg) end
    footer("Press any key")
    waitKeyResponsive(function()
        header(title, "Command sent to turtle #" .. tostring(selected))
        center(math.min(H - 2, contentTop() + 1), detail, C.good, C.bg)
        if note and H >= 10 then center(math.min(H - 2, contentTop() + 3), note, C.muted, C.bg) end
        footer("Press any key")
    end)
end

local function sendTask(command, prompt, title)
    if not choose() then return end
    local amount = askAmount(prompt)
    if amount then
        send(selected, command, amount)
        showSent(title, "Amount: " .. tostring(amount) .. " blocks", "The turtle will run the task and report its status")
    end
end

local function askMiningMode()
    local function draw()
        header("CHOOSE A MINING MODE", "Choose how the turtle should mine")
        local y = contentTop()
        if H >= 13 then
            set(3, y, "[1] Ore-focused", C.good, C.bg)
            set(5, y + 1, "Collects ores around the tunnel: above, below and both sides.", C.muted, C.bg)
            set(3, y + 3, "[2] Mine everything", C.gold, C.bg)
            set(5, y + 4, "Mines every block around the tunnel.", C.muted, C.bg)
            set(5, y + 6, "Both modes dig a tunnel straight ahead.", C.accent, C.bg)
        else
            set(3, y, "[1] Ore-focused", C.good, C.bg)
            set(3, y + 1, "[2] Mine everything", C.gold, C.bg)
        end
        footer("1 or 2: select   |   Q: cancel")
        return promptLine(H - 1, "Mode: ")
    end

    local choice = readResponsive(draw)
    if choice == "1" then return "ores" end
    if choice == "2" then return "all" end
    return nil
end

local function sendAutoMine()
    if not choose() then return end
    local amount = askAmount("How far should the turtle travel? (1-10,000 blocks)")
    if not amount then return end
    local mode = askMiningMode()
    if not mode then return end

    if not confirm("START AUTO MINING?", "Make sure the home chest is directly behind the turtle.") then return end
    send(selected, "AUTO_MINE", { distance = amount, mode = mode })
    showSent("AUTO MINING STARTED", "Distance: " .. tostring(amount) .. " blocks",
        mode == "ores" and "Mode: Ore-focused. The turtle returns to the home chest when finished." or
        "Mode: Mine everything. The turtle returns to the home chest when finished.")
end

local function monitor()
    scan()
    local page = 1
    while true do
        local ids = sortedIds(false)
        header("LIVE MONITOR", "Live turtle status updates")
        local top = contentTop()
        local compact = H < 16 or W < 38
        local cardHeight = compact and 2 or 6
        local promptY = math.max(top + 1, H - 2)
        local perPage = math.max(1, math.floor((promptY - top) / (cardHeight + 1)))
        local pages = math.max(1, math.ceil(#ids / perPage))
        page = math.max(1, math.min(pages, page))
        local first = (page - 1) * perPage + 1
        local last = math.min(#ids, first + perPage - 1)
        if #ids == 0 then
            center(math.min(H - 2, top + 1), "No turtles discovered", C.warn, C.bg)
        else
            local y = top
            for i = first, last do
                drawDeviceCard(y, ids[i], turtles[ids[i]], compact)
                y = y + cardHeight + 1
            end
        end
        if pages > 1 then set(3, promptY - 1, "Page " .. page .. "/" .. pages .. "  (N/P)", C.muted, C.bg) end
        footer("N/P: pages   |   Q: back   |   Auto-refresh: 1s")

        local timer = os.startTimer(1)
        local redraw = false
        while true do
            local event, a, b = os.pullEvent()
            if event == "key" and a == keys.q then
                return
            elseif event == "key" and a == keys.n then
                page = page + 1
                redraw = true
                break
            elseif event == "key" and a == keys.p then
                page = math.max(1, page - 1)
                redraw = true
                break
            elseif event == "term_resize" or event == "monitor_resize" then
                refreshSize()
                redraw = true
                break
            elseif event == "rednet_message" then
                local id, msg = a, b
                if type(msg) == "table" and msg.kind == "REPORT" then
                    msg.lastSeen = os.clock()
                    msg.online = true
                    turtles[id] = msg
                end
            elseif event == "timer" and a == timer then
                for _, info in pairs(turtles) do
                    if info.lastSeen and os.clock() - info.lastSeen > 8 then info.online = false end
                end
                redraw = true
                break
            end
        end
        if not redraw then return end
    end
end

local utilityItems = {
    { "1", "Turn left", "TURN_LEFT", "Turn 90 degrees", C.accent },
    { "2", "Turn right", "TURN_RIGHT", "Turn 90 degrees", C.accent },
    { "3", "Dig above", "DIG_UP", "Remove the block above the turtle", C.gold },
    { "4", "Dig below", "DIG_DOWN", "Remove the block below the turtle", C.gold },
    { "5", "Refuel", "REFUEL", "Use fuel items from the turtle inventory", C.good },
    { "6", "Unload inventory", "DUMP", "Into a chest directly in front of the turtle", C.warn },
    { "7", "Emergency stop", "STOP", "Stop the current task", C.bad }
}

local function utilities()
    if not choose() then return end
    local page = 1
    while true do
        local function draw()
            header("TURTLE TOOLS", "Selected device #" .. tostring(selected))
            local top = contentTop()
            local promptY = math.max(top + 1, H - 2)
            local compact = H < 13 or W < 42
            local columns = (not compact and W >= 52) and 2 or 1
            local rowHeight = compact and 1 or 2
            local availableRows = math.max(1, promptY - top)
            local perColumn = math.max(1, math.floor(availableRows / rowHeight))
            local perPage = perColumn * columns
            local pages = math.max(1, math.ceil(#utilityItems / perPage))
            page = math.max(1, math.min(pages, page))
            local first = (page - 1) * perPage + 1
            local last = math.min(#utilityItems, first + perPage - 1)
            for i = first, last do
                local localIndex = i - first
                local col = math.floor(localIndex / perColumn)
                local row = localIndex % perColumn
                local x = columns == 2 and (col == 0 and 3 or math.floor(W / 2) + 2) or 3
                local y = top + row * rowHeight
                local item = utilityItems[i]
                set(x, y, "[" .. item[1] .. "] " .. item[2], item[5], C.bg)
                if rowHeight > 1 then set(x + 2, y + 1, item[4], C.muted, C.bg) end
            end
            footer("1-7: action   |   8: back" .. (pages > 1 and "   |   N/P: pages" or ""))
            return promptLine(promptY, "Choose a tool: ")
        end

        local choice = readResponsive(draw)
        if choice == "8" or choice == "q" or choice == "Q" then return
        elseif choice == "n" or choice == "N" then page = page + 1
        elseif choice == "p" or choice == "P" then page = math.max(1, page - 1)
        else
            local item
            for _, candidate in ipairs(utilityItems) do
                if candidate[1] == choice then item = candidate break end
            end
            if item then
                if item[3] == "STOP" and not confirm("EMERGENCY STOP", "Returns to the home chest before stopping.") then
                    -- User cancelled.
                elseif item[3] == "DUMP" and not confirm("UNLOAD INVENTORY?", "Place a chest directly in front of the turtle.") then
                    -- User cancelled.
                else
                    send(selected, item[3])
                    local note = item[3] == "DUMP" and "A chest must be directly in front of the turtle." or
                        item[3] == "REFUEL" and "Fuel must be in the turtle inventory." or
                        item[3] == "STOP" and "Returns to the home chest before stopping." or
                        "Sent to the turtle over the wireless network."
                    showSent("COMMAND SENT", item[2], note)
                end
            end
        end
    end
end

local helpPages = {
    {
        "GETTING STARTED",
        "1. Connect a wireless modem to this computer.",
        "2. Add a wireless modem upgrade to the turtle.",
        "3. Copy turtle.lua to the turtle and run it.",
        "4. Run control.lua on this computer.",
        "5. Choose Discover Turtles to test the link.",
    },
    {
        "HOME BASE SETUP",
        "1. Place a chest, barrel or shulker box.",
        "2. Place the turtle directly in front of it.",
        "3. The home container must be BEHIND the turtle.",
        "4. Point the turtle away from the container.",
        "5. Keep its starting direction unchanged.",
    },
    {
        "AUTO MINING MODES",
        "Ore-focused: checks above, below and both sides.",
        "The turtle still digs a tunnel straight ahead.",
        "Mine everything: clears all four tunnel sides.",
        "When full, the turtle returns home and unloads.",
        "It then tries to resume the same mining route.",
    },
    {
        "FUEL & TROUBLESHOOTING",
        "Keep coal or fuel items in the turtle inventory.",
        "The turtle does not collect fuel from its home chest.",
        "Chest full: make room in the home container.",
        "Home chest missing: check behind the turtle.",
        "Return path blocked: clear the tunnel manually.",
    },
    {
        "PIXELBOX DISPLAY",
        "The dashboard uses PixelBox Lite for its pixel backdrop.",
        "Keep pixelbox_lite.lua beside control.lua on this computer.",
        "The pixel backdrop automatically resizes with the terminal.",
        "If PixelBox cannot load, the text-only UI remains available.",
    }
}

local function helpScreen()
    local page = 1
    while true do
        local function draw()
            header("HELP & SETUP GUIDE", "A quick guide to setup and automated mining")
            local lines = helpPages[page]
            local y = contentTop()
            for i, line in ipairs(lines) do
                set(3, y + i - 1, i == 1 and ("[ " .. line .. " ]") or line,
                    i == 1 and C.accent or C.text, C.bg)
            end
            if H >= 15 then
                local tip = "TIP: Test the setup with a short 16-block run."
                set(3, math.min(H - 3, y + #lines + 1), tip, C.gold, C.bg)
            end
            footer("N: next   |   P: back   |   Q: close   |   Page " .. page .. "/" .. #helpPages)
        end
        local key = waitKeyResponsive(draw)
        if key == keys.q or key == keys.escape then return
        elseif key == keys.n or key == keys.right then page = math.min(#helpPages, page + 1)
        elseif key == keys.p or key == keys.left then page = math.max(1, page - 1)
        else return end
    end
end

local menuItems = {
    { "1", "Discover Turtles", "Find turtles on the wireless network", C.accent },
    { "2", "Device List", "View fuel, inventory and status", C.text },
    { "3", "Live Monitor", "Watch mining progress and status", C.text },
    { "4", "Mine Forward", "Dig forward for a set distance", C.gold },
    { "5", "Dig Tunnel", "Dig forward and clear above and below", C.gold },
    { "6", "Auto Mining", "Mine, return home, unload and resume", C.good },
    { "7", "Turtle Tools", "Turn, dig, refuel and emergency stop", C.accent },
    { "8", "Help & Setup", "Connect turtles and set up a home chest", C.warn },
    { "9", "Exit", "Close the control center", C.bad }
}

local menuPage = 1
local firstScanDone = false
while true do
    if not firstScanDone then
        header("WELCOME", "Checking for nearby turtles...")
        center(math.min(H - 2, contentTop() + 1), "Scanning the wireless network for turtles", C.muted, C.bg)
        footer("Please wait")
        scan()
        firstScanDone = true
    end

    local function drawMainMenu()
        header("CONTROL DASHBOARD", "Manage your mining turtles")
        if H >= 10 then
            fillLine(5, C.panel)
            set(2, 5, "ONLINE: " .. tostring(onlineCount()), onlineCount() > 0 and C.good or C.warn, C.panel)
            local chosenText = selected and ("SELECTED: #" .. tostring(selected)) or "Choose a turtle to start a task"
            if W >= 48 then
                set(math.max(18, W - uLen(chosenText) - 1), 5, chosenText, C.text, C.panel)
            end
        end

        local top = contentTop()
        local promptY = math.max(top + 1, H - 2)
        local compact = H < 12
        local columns = (not compact and W >= 78) and 2 or 1
        local lineHeight = compact and 1 or 2
        local available = math.max(1, promptY - top)
        local perColumn = math.max(1, math.floor(available / lineHeight))
        local perPage = perColumn * columns
        local pages = math.max(1, math.ceil(#menuItems / perPage))
        menuPage = math.max(1, math.min(pages, menuPage))
        local first = (menuPage - 1) * perPage + 1
        local last = math.min(#menuItems, first + perPage - 1)
        local colWidth = columns == 2 and math.floor((W - 5) / 2) or (W - 4)

        for i = first, last do
            local localIndex = i - first
            local col = math.floor(localIndex / perColumn)
            local row = localIndex % perColumn
            local x = columns == 2 and (col == 0 and 3 or math.floor(W / 2) + 2) or 3
            local y = top + row * lineHeight
            local item = menuItems[i]
            local tileWidth = math.max(1, colWidth - 1)
            if lineHeight > 1 then
                fillLine(y, C.panel, x, tileWidth)
                set(x + 1, y, "[" .. item[1] .. "]", C.accent, C.panel)
                set(x + 6, y, item[2], item[4], C.panel)
                set(x + 2, y + 1, item[3], C.muted, C.bg)
            else
                set(x, y, "[" .. item[1] .. "] " .. item[2], item[4], C.bg)
            end
        end

        local footerText = (pages > 1 and "N/P: pages   |   " or "") .. "Choose an option   |   Q: exit"
        if pixelBoxError and W >= 54 then footerText = footerText .. "   |   PixelBox fallback" end
        footer(footerText)
        return promptLine(promptY, "Choose: ")
    end

    local choice = readResponsive(drawMainMenu)
    if choice == "n" or choice == "N" then
        menuPage = menuPage + 1
    elseif choice == "p" or choice == "P" then
        menuPage = math.max(1, menuPage - 1)
    elseif choice == "q" or choice == "Q" or choice == "9" then
        break
    elseif choice == "1" then
        scanScreen()
    elseif choice == "2" then
        deviceList()
    elseif choice == "3" then
        monitor()
    elseif choice == "4" then
        sendTask("MINE", "How many blocks should the turtle mine? (1-10,000)", "TASK SENT")
    elseif choice == "5" then
        sendTask("TUNNEL", "How long should the tunnel be? (1-10,000 blocks)", "TASK SENT")
    elseif choice == "6" then
        sendAutoMine()
    elseif choice == "7" then
        utilities()
    elseif choice == "8" then
        helpScreen()
    end
end

rednet.close(peripheral.getName(modem))
refreshSize()
clear()
center(math.floor(H / 2), "Turtle Control Center closed", C.muted, C.bg)
