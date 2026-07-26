-- ************************************************************************
-- **        ██████  ██████   █████  ██    ██ ███████ ███    ██          **
-- **        ██   ██ ██   ██ ██   ██ ██    ██ ██      ████   ██          **
-- **        ██████  ██████  ███████ ██    ██ █████   ██ ██  ██          **
-- **        ██   ██ ██   ██ ██   ██  ██  ██  ██      ██  ██ ██          **
-- **        ██████  ██   ██ ██   ██   ████   ███████ ██   ████          **
-- ************************************************************************
-- ** All rights reserved. This content is protected by © Copyright law. **
-- ************************************************************************

BB_CS_Server = {}

---@param worldObjects IsoObject[]
---@param priableObject IsoObject
---@param playerObj IsoPlayer
function BB_CS_Server.PryDoorOrWindowOpen(worldObjects, priableObject, playerObj)

    if instanceof(priableObject, "IsoDoor") then --[[@cast priableObject IsoDoor]]

        priableObject:setLockedByKey(false)

        local doubleDoorObjects = buildUtil.getDoubleDoorObjects(priableObject)
        for i=1, #doubleDoorObjects do
            local object = doubleDoorObjects[i] --[[@type IsoDoor]]
            object:setLockedByKey(false)
        end

        local garageDoorObjects = buildUtil.getGarageDoorObjects(priableObject)
        for i=1, #garageDoorObjects do
            local object = garageDoorObjects[i] --[[@type IsoDoor]]
            object:setLockedByKey(false)
            playerObj:getXp():AddXP(Perks.Strength, 5)
        end

        ISTimedActionQueue.add(ISOpenCloseDoor:new(playerObj, priableObject))
        BB_CS_Utils.TryPlaySoundClip(playerObj, "BreakBarricadePlank")
        playerObj:getXp():AddXP(Perks.Strength, 7)

    elseif instanceof(priableObject, "IsoWindow") then --[[@cast priableObject IsoWindow]]
        
        if ZombRand(100)+1 > SandboxVars.CommonSense.WindowShatterChance then
            priableObject:setIsLocked(false) -- Code snippet thanks to "Buffy"!
            priableObject:setPermaLocked(false)
            ISTimedActionQueue.add(ISOpenCloseWindow:new(playerObj, priableObject))
            playerObj:getXp():AddXP(Perks.Strength, 4)
        else
            priableObject:setSmashed(true)
            BB_CS_Utils.TryPlaySoundClip(playerObj, "SmashWindow")
            playerObj:getXp():AddXP(Perks.Strength, 3)
        end
    end
end

---@param playerObj IsoPlayer
---@param args table
local function removeResources(playerObj, args)
    local cell = playerObj:getCell()
	local sq = cell:getGridSquare(args.square.x, args.square.y, args.square.z)
    if not sq then return end

    local objs = sq:getObjects()
    for n = objs:size()-1, 0, -1 do

        local obj = objs:get(n)
        local sprite =  obj:getSprite()
        local spriteName = sprite and sprite:getName() or ""
        if spriteName == args.spriteName then
            sledgeDestroy(obj)
            sq:transmitRemoveItemFromSquare(obj)
        end
    end
end

---@param playerObj IsoPlayer
---@param args table
local function giveItem(playerObj, args)
    local inventory = playerObj:getInventory()
    local item = inventory:AddItem(args.itemName)
    if instanceof(item, "InventoryItem") then --[[@cast item InventoryItem]]
        sendAddItemToContainer(inventory, item)
    end
end

---@param module string
---@param command string
---@param playerObj IsoPlayer
---@param args table
local function onClientCommand(module, command, playerObj, args)
    if module ~= "CommonSense" then return end
    if command == "RemoveResources" then
        removeResources(playerObj, args)
    elseif command == "GiveItem" then
        giveItem(playerObj, args)
    end
end

Events.OnClientCommand.Add(onClientCommand)