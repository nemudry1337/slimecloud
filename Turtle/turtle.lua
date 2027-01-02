-- Turtle Control Center - autonomous mining agent
-- Requires a wireless modem attached to the turtle.
-- Home setup: place a chest directly behind the turtle, with the turtle facing away from it.

local PROTOCOL = "TURTLE_OS"
local modem = peripheral.find("modem")
if not modem then error("Wireless modem not found") end
rednet.open(peripheral.getName(modem))

local NAME = "Mining Turtle"
local task = "Idle"
local status = "ONLINE"
local stopRequested = false
local homeTrips = 0
local distanceFromHome = 0
local miningMode = "ores"

local function inventoryData()
    local items = {}
    local total, used = 0, 0
    for slot = 1, 16 do
        local item = turtle.getItemDetail(slot)
        if item then
            used = used + 1
            total = total + item.count
            items[#items + 1] = {
                name = item.displayName or item.name,
                count = item.count
            }
        end
    end
    return items, total, used
end

local function freeSpace()
    local space = 0
    for slot = 1, 16 do
        space = space + turtle.getItemSpace(slot)
    end
    return space
end

local function makeReport()
    local items, total, used = inventoryData()
    return {
        kind = "REPORT",
        name = NAME,
        status = status,
        fuel = turtle.getFuelLevel(),
        task = task,
        inventory = items,
        itemCount = total,
        usedSlots = used,
        freeSpace = freeSpace(),
        homeTrips = homeTrips,
        distanceFromHome = distanceFromHome,
        miningMode = miningMode
    }
end

local function report(to)
    local data = makeReport()
    if to then
        rednet.send(to, data, PROTOCOL)
    else
        rednet.broadcast(data, PROTOCOL)
    end
end

local function pollControlMessages()
    while true do
        local id, msg = rednet.receive(PROTOCOL, 0)
        if not id then return end
        if type(msg) == "table" then
            if msg.command == "STOP" then
                stopRequested = true
                rednet.send(id, { kind = "ACK", status = "STOPPING", message = "Stop requested" }, PROTOCOL)
            elseif msg.command == "PING" then
                report(id)
            end
        end
    end
end

local function turnAround()
    turtle.turnLeft()
    turtle.turnLeft()
end

local function isOre(blockName)
    if type(blockName) ~= "string" then return false end
    local name = blockName:lower()
    return name:find("ore", 1, true) ~= nil
        or name:find("ancient_debris", 1, true) ~= nil
end

local function isContainer(blockName)
    if type(blockName) ~= "string" then return false end
    local name = blockName:lower()
    return name:find("chest", 1, true) ~= nil
        or name:find("barrel", 1, true) ~= nil
        or name:find("shulker_box", 1, true) ~= nil
end

local function hasHomeChestBehind()
    turnAround()
    local found, block = turtle.inspect()
    turnAround()
    return found and block and isContainer(block.name)
end

local function mineVertical(direction, mode)
    local found, block
    if direction == "up" then
        found, block = turtle.inspectUp()
        if found and (mode == "all" or isOre(block.name)) then
            return turtle.digUp()
        end
    else
        found, block = turtle.inspectDown()
        if found and (mode == "all" or isOre(block.name)) then
            return turtle.digDown()
        end
    end
    return true
end

local function mineSide(left, mode)
    if left then turtle.turnLeft() else turtle.turnRight() end
    local found, block = turtle.inspect()
    local ok = true
    if found and (mode == "all" or isOre(block.name)) then
        ok = turtle.dig()
    end
    if left then turtle.turnRight() else turtle.turnLeft() end
    return ok
end

local function mineAround(mode)
    if not mineVertical("up", mode) then return false, "Cannot mine above" end
    if not mineVertical("down", mode) then return false, "Cannot mine below" end
    if not mineSide(true, mode) then return false, "Cannot mine left side" end
    if not mineSide(false, mode) then return false, "Cannot mine right side" end
    return true
end

local function clearAndMoveForward()
    local tries = 0
    while turtle.detect() and tries < 8 do
        if not turtle.dig() then
            return false, "Cannot dig forward (blocked or unbreakable block)"
        end
        tries = tries + 1
        sleep(0.15)
    end
    if turtle.detect() then return false, "Forward path is blocked" end

    for attempt = 1, 4 do
        if turtle.forward() then return true end
        if turtle.detect() then
            if not turtle.dig() then return false, "Cannot clear forward path" end
        else
            sleep(0.2)
        end
    end
    return false, "Movement failed"
end

local function moveBackOne()
    if turtle.back() then return true end

    -- If falling gravel/sand or another block closed the cleared tunnel,
    -- turn toward home, clear one block, move through it, and restore heading.
    turnAround()
    local tries = 0
    while turtle.detect() and tries < 8 do
        if not turtle.dig() then
            turnAround()
            return false
        end
        tries = tries + 1
        sleep(0.15)
    end
    local moved = turtle.forward()
    turnAround()
    return moved
end

local function returnHome(distance)
    local movedBack = 0
    for _ = 1, distance do
        if not moveBackOne() then
            distanceFromHome = distance - movedBack
            return false, "Return path blocked"
        end
        movedBack = movedBack + 1
        distanceFromHome = distance - movedBack
        if movedBack % 5 == 0 then report() end
    end
    distanceFromHome = 0
    return true
end

local function fuelLevel()
    local fuel = turtle.getFuelLevel()
    if fuel == "unlimited" then return math.huge end
    return tonumber(fuel) or 0
end

local function travelBackToWork(distance)
    local moved = 0
    for _ = 1, distance do
        local ok, reason = clearAndMoveForward()
        if not ok then
            distanceFromHome = moved
            return false, moved, reason
        end
        moved = moved + 1
        distanceFromHome = moved
    end
    return true, moved
end

local function resumeFromHome(distance)
    if fuelLevel() < (2 * distance + 3) then
        status = "NEEDS FUEL"
        task = "Not enough fuel to resume the mining route"
        report()
        return false, distance
    end

    status = "RETURNING TO WORK"
    task = "Re-entering the mined tunnel"
    report()
    local traveled, moved, travelReason = travelBackToWork(distance)
    if not traveled then
        local returned = returnHome(moved)
        status = returned and "BLOCKED" or "RETURN BLOCKED"
        task = travelReason or "Could not resume mining tunnel"
        report()
        return false, moved
    end

    distanceFromHome = moved
    return true, moved
end

local function dumpAtHome()
    local oldSlot = turtle.getSelectedSlot()
    turnAround()

    local found, block = turtle.inspect()
    if not found or not block or not isContainer(block.name) then
        turnAround()
        turtle.select(oldSlot)
        return false, "Home chest missing"
    end

    for slot = 1, 16 do
        turtle.select(slot)
        while turtle.getItemCount(slot) > 0 do
            if not turtle.drop() then break end
        end
    end

    turnAround()
    turtle.select(oldSlot)

    local _, total = inventoryData()
    if total > 0 then
        return false, "Home chest full; some items remain"
    end

    homeTrips = homeTrips + 1
    report()
    return true
end

local function refuelTo(targetFuel)
    if fuelLevel() == math.huge then return end
    local oldSlot = turtle.getSelectedSlot()
    for slot = 1, 16 do
        if fuelLevel() >= targetFuel then break end
        turtle.select(slot)
        while turtle.getItemCount(slot) > 0 and fuelLevel() < targetFuel do
            if not turtle.refuel(1) then break end
        end
    end
    turtle.select(oldSlot)
end

local function finishAtHome(distance, finalStatus, finalTask)
    status = "RETURNING"
    task = "Returning to home chest"
    report()

    local ok, reason = returnHome(distance)
    if not ok then
        status = "RETURN BLOCKED"
        task = reason
        report()
        return false
    end

    -- Use spare fuel items collected during mining before depositing the loot.
    if finalStatus == "PAUSED - INVENTORY" or finalStatus == "NEEDS FUEL" then
        refuelTo(2 * distance + 100)
    end

    local dumped, dumpReason = dumpAtHome()
    if not dumped then
        status = "CHEST FULL OR MISSING"
        task = dumpReason
        report()
        return false
    end

    status = finalStatus or "ONLINE"
    task = finalTask or "Idle"
    distanceFromHome = 0
    report()
    return true
end

local function mineManual(amount, makeTunnel)
    task = makeTunnel and "Digging tunnel" or "Mining forward"
    status = "WORKING"
    stopRequested = false
    report()

    for i = 1, amount do
        pollControlMessages()
        if stopRequested then
            task = "Stopped by controller"
            status = "STOPPED"
            report()
            return
        end

        if fuelLevel() <= 0 then
            status = "NEEDS FUEL"
            task = "Stopped: no fuel"
            report()
            return
        end

        local ok, reason = clearAndMoveForward()
        if not ok then
            status = "BLOCKED"
            task = reason
            report()
            return
        end

        if makeTunnel then
            while turtle.detectUp() do
                if not turtle.digUp() then break end
                sleep(0.15)
            end
            while turtle.detectDown() do
                if not turtle.digDown() then break end
                sleep(0.15)
            end
        end

        if i % 2 == 0 then report() end
    end

    task = "Idle"
    status = "ONLINE"
    report()
end

local function autoMine(data)
    local amount = tonumber(data.distance)
    local mode = data.mode == "all" and "all" or "ores"
    if not amount or amount < 1 or amount > 10000 then return end
    amount = math.floor(amount)

    if not hasHomeChestBehind() then
        status = "HOME CHEST MISSING"
        task = "Place a chest behind the turtle, then restart the task"
        report()
        return
    end

    stopRequested = false
    miningMode = mode
    local progress = 0
    local reason = "Mining complete"
    local finalStatus = "DONE"
    task = mode == "all" and "Auto mining: all blocks" or "Auto mining: ores"
    status = "WORKING"
    distanceFromHome = 0
    report()

    while progress < amount do
        pollControlMessages()
        if stopRequested then
            reason = "Stopped by controller"
            finalStatus = "STOPPED"
            break
        end

        if freeSpace() <= 0 then
            reason = "Inventory full"
            finalStatus = "PAUSED - INVENTORY"
            local returned = finishAtHome(progress, finalStatus, reason)
            if not returned then return end

            -- Re-enter the existing tunnel only when fuel covers another
            -- complete outward/return journey.
            local resumed, moved = resumeFromHome(progress)
            if not resumed then return end
            progress = moved
            status = "WORKING"
            task = "Mining resumed after unloading"
            report()
        end

        -- Keep enough fuel for the return trip and a possible trip back to
        -- the current mining position after an inventory unload.
        if fuelLevel() < (progress + 4) then
            reason = "Low fuel - returning home to refuel"
            finalStatus = "NEEDS FUEL"
            local returned = finishAtHome(progress, finalStatus, reason)
            if not returned then return end
            local resumed, moved = resumeFromHome(progress)
            if not resumed then return end
            progress = moved
            finalStatus = "DONE"
            reason = "Mining complete"
            status = "WORKING"
            task = "Mining resumed after refueling"
            report()
        end

        local ok, mineReason = mineAround(mode)
        if not ok then
            reason = mineReason
            finalStatus = "BLOCKED"
            break
        end

        if freeSpace() <= 0 then
            -- Do not move into another block with a completely full inventory.
            reason = "Inventory full"
            finalStatus = "PAUSED - INVENTORY"
            local returned = finishAtHome(progress, finalStatus, reason)
            if not returned then return end
            local resumed, moved = resumeFromHome(progress)
            if not resumed then return end
            progress = moved
            status = "WORKING"
        else
            local moved, moveReason = clearAndMoveForward()
            if not moved then
                reason = moveReason
                finalStatus = "BLOCKED"
                break
            end
            progress = progress + 1
            distanceFromHome = progress
        end

        if progress % 3 == 0 then
            task = "Mining " .. progress .. "/" .. amount .. " blocks"
            report()
        end
    end

    finishAtHome(progress, finalStatus, reason)
    distanceFromHome = 0
    miningMode = mode
    report()
end

local function utility(command)
    status = "WORKING"
    task = command
    report()

    if command == "TURN_LEFT" then
        turtle.turnLeft()
    elseif command == "TURN_RIGHT" then
        turtle.turnRight()
    elseif command == "DIG_UP" then
        if turtle.detectUp() then turtle.digUp() end
    elseif command == "DIG_DOWN" then
        if turtle.detectDown() then turtle.digDown() end
    elseif command == "REFUEL" then
        local oldSlot = turtle.getSelectedSlot()
        for slot = 1, 16 do
            turtle.select(slot)
            if turtle.getFuelLevel() == "unlimited" then break end
            if turtle.refuel(0) then
                turtle.refuel()
            end
        end
        turtle.select(oldSlot)
    elseif command == "DUMP" then
        local oldSlot = turtle.getSelectedSlot()
        for slot = 1, 16 do
            turtle.select(slot)
            if turtle.getItemCount(slot) > 0 then turtle.drop() end
        end
        turtle.select(oldSlot)
    elseif command == "STOP" then
        stopRequested = true
    end

    if command ~= "STOP" then
        task = "Idle"
        status = "ONLINE"
    else
        task = "Stop requested"
        status = "STOPPING"
    end
    report()
end

print("Turtle Control Center agent")
print("Name: " .. NAME)
print("Home chest: directly behind the turtle")
print("Waiting for commands...")

local lastReport = 0
while true do
    local id, msg = rednet.receive(PROTOCOL, 2)

    if id and type(msg) == "table" then
        if msg.command == "PING" then
            report(id)
        elseif msg.command == "MINE" then
            local amount = tonumber(msg.data)
            if amount and amount >= 1 and amount <= 10000 then
                mineManual(math.floor(amount), false)
            end
        elseif msg.command == "TUNNEL" then
            local amount = tonumber(msg.data)
            if amount and amount >= 1 and amount <= 10000 then
                mineManual(math.floor(amount), true)
            end
        elseif msg.command == "AUTO_MINE" and type(msg.data) == "table" then
            autoMine(msg.data)
        elseif msg.command == "TURN_LEFT" or msg.command == "TURN_RIGHT"
            or msg.command == "DIG_UP" or msg.command == "DIG_DOWN"
            or msg.command == "REFUEL" or msg.command == "DUMP" or msg.command == "STOP" then
            utility(msg.command)
        end
    end

    if os.clock() - lastReport >= 5 then
        report()
        lastReport = os.clock()
    end
end
