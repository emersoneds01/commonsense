-- ************************************************************************
-- **        ██████  ██████   █████  ██    ██ ███████ ███    ██          **
-- **        ██   ██ ██   ██ ██   ██ ██    ██ ██      ████   ██          **
-- **        ██████  ██████  ███████ ██    ██ █████   ██ ██  ██          **
-- **        ██   ██ ██   ██ ██   ██  ██  ██  ██      ██  ██ ██          **
-- **        ██████  ██   ██ ██   ██   ████   ███████ ██   ████          **
-- ************************************************************************
-- ** All rights reserved. This content is protected by © Copyright law. **
-- ************************************************************************

BB_CS_PryUtils = {}

---@param item InventoryItem
function BB_CS_PryUtils.PredicateNotBroken(item)
	return not item:isBroken()
end

---@param playerObj IsoPlayer
---@param override boolean|nil
---@return InventoryItem|nil
function BB_CS_PryUtils.GetPryingTool(playerObj, override)

    if override then return nil end
    if not playerObj then return nil end

    local playerInv = playerObj:getInventory()
    local pryingTool = nil

	for _, tool in pairs(CommonSense.PryingTools) do
        pryingTool = playerInv:getFirstTypeEvalRecurse(tool, BB_CS_PryUtils.PredicateNotBroken)
        if pryingTool then break end
  	end

    return pryingTool
end

---@param priableObject IsoObject
---@param getSoundType boolean
---@return string
function BB_CS_PryUtils.GetProperSound(priableObject, getSoundType)

    if #buildUtil.getGarageDoorObjects(priableObject) > 0 then
        if getSoundType then return "Metal" end
        return "PrisonMetalDoorBlocked"
    else
        if getSoundType then return "Wooden" end
        return "BeginRemoveBarricadePlank"
    end
end

-- --- Wait for player to equip tool.
-- --- This function is a shameful, steaming pile of pasta. I blame TIS for the noodles and LUA for the sauce.
-- ---@param worldobjects IsoObject[]|BaseVehicle
-- ---@param playerObj IsoPlayer
-- ---@param priableObject GameEntity
-- ---@param actionType string
-- ---@param toolID string
-- ---@param toolContainer ItemContainer?
-- function BB_CS_PryUtils.Loop(worldobjects, playerObj, priableObject, actionType, toolID, toolContainer)

--     if playerObj:hasEquipped(toolID) then return end

--     BB_CS_Utils.DelayFunction(function()
--         if not playerObj:hasEquipped(toolID) then
--             BB_CS_PryUtils.Loop(worldobjects, playerObj, priableObject, actionType, toolID, toolContainer)
--             return
--         end

--         if(actionType == "pryDoorOrWindow") then --[[@cast worldobjects (IsoObject[])]]
--             luautils.walkAdjWindowOrDoor(playerObj, priableObject:getSquare(), priableObject)
--             ISTimedActionQueue.add(BB_CS_PryTimedAction:PryDoorOrWindow(worldobjects, priableObject, playerObj, toolContainer, 190))

--         elseif(actionType == "PryVehicleDoor") then --[[@cast worldobjects BaseVehicle]]
--             ISTimedActionQueue.add(BB_CS_PryTimedAction:PryVehicleDoor(worldobjects, priableObject, playerObj, toolContainer, 190))
--         end
--     end, 10, true)
-- end

---@param worldobjects IsoObject[]
---@param priableObject GameEntity
---@param playerObj IsoPlayer
---@param pryingTool InventoryItem
function BB_CS_PryUtils.PryDoorOrWindowOpen(worldobjects, priableObject, playerObj, pryingTool)

    local toolID = pryingTool:getFullType()
    local toolContainer = nil

    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, pryingTool)
    
    if not playerObj:hasEquipped(toolID) then
        toolContainer = pryingTool:getContainer()
        ISInventoryPaneContextMenu.equipWeapon(pryingTool, true, true, playerObj:getPlayerNum())
    end

    luautils.walkAdjWindowOrDoor(playerObj, priableObject:getSquare(), priableObject, true)
    ISTimedActionQueue.add(BB_CS_PryTimedAction:PryDoorOrWindow(worldobjects, priableObject, playerObj, toolContainer, 190))
    --BB_CS_PryUtils.Loop(worldobjects, playerObj, priableObject, "pryDoorOrWindow", toolID, toolContainer)
end

---@param vehicle BaseVehicle
---@param vehiclePart VehiclePart
---@param playerObj IsoPlayer
---@param pryingTool InventoryItem
function BB_CS_PryUtils.PryVehicleOpen(vehicle, vehiclePart, playerObj, pryingTool)

    local toolID = pryingTool:getFullType()
    local toolContainer = nil

    ISInventoryPaneContextMenu.transferIfNeeded(playerObj, pryingTool)

    if not playerObj:hasEquipped(toolID) then
        toolContainer = pryingTool:getContainer()
        ISInventoryPaneContextMenu.equipWeapon(pryingTool, true, true, playerObj:getPlayerNum())
        --BB_CS_PryUtils.Loop(vehicle, playerObj, vehiclePart, "PryVehicleDoor", toolID, toolContainer)
    end
    
    ISTimedActionQueue.add(BB_CS_PryTimedAction:PryVehicleDoor(vehicle, vehiclePart, playerObj, toolContainer, 190))
end

---@param playerObj IsoPlayer
---@param failBoost integer
---@return boolean
function BB_CS_PryUtils.PrySuccessfully(playerObj, failBoost)

    if playerObj:hasTrait(CharacterTrait.BURGLAR) then
        return (ZombRand(10) > 1)
    end

    local succeedChance = ZombRand(100)
    local strengthLevel = playerObj:getPerkLevel(Perks.Strength)
    local failChance = ((180 / strengthLevel) + failBoost) * SandboxVars.CommonSense.PryingChanceMultiplier

    return (succeedChance > failChance)
end
