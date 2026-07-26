-- ************************************************************************
-- **        ██████  ██████   █████  ██    ██ ███████ ███    ██          **
-- **        ██   ██ ██   ██ ██   ██ ██    ██ ██      ████   ██          **
-- **        ██████  ██████  ███████ ██    ██ █████   ██ ██  ██          **
-- **        ██   ██ ██   ██ ██   ██  ██  ██  ██      ██  ██ ██          **
-- **        ██████  ██   ██ ██   ██   ████   ███████ ██   ████          **
-- ************************************************************************
-- ** All rights reserved. This content is protected by © Copyright law. **
-- ************************************************************************

require "TimedActions/ISBaseTimedAction"

---@class BB_CS_PryTimedAction : ISBaseTimedAction
---@field typeTimeAction string
---@field worldObjects IsoObject[]
---@field vehicle BaseVehicle
---@field vehicleID integer
---@field priableObject GameEntity
---@field priableObjectID integer
---@field character IsoPlayer
---@field container ItemContainer
---@field stopOnWalk boolean
---@field stopOnRun boolean
---@field maxTime number
---@field fromHotbar boolean
BB_CS_PryTimedAction = ISBaseTimedAction:derive("BB_CS_PryTimedAction")

local function tryReturnTool(character, container)
    local tool = character:getPrimaryHandItem()
    local currentToolContainer = tool and tool:getContainer()
    if not container or not currentToolContainer then return end

    if container ~= currentToolContainer then
        ISTimedActionQueue.add(ISInventoryTransferAction:new(character, tool, currentToolContainer, container))
    elseif tool:isEquipped() then
        ISTimedActionQueue.add(ISUnequipAction:new(character, tool, 50))
    end
end

function BB_CS_PryTimedAction:isValid()
    local tool = BB_CS_PryUtils.GetPryingTool(self.character)
    local type = tool and tool:getFullType() or ""
    return self.character:hasEquipped(type) --[[@diagnostic disable-line: return-type-mismatch, redundant-return-value]]
end

function BB_CS_PryTimedAction:start()

    if self.typeTimeAction == "pryDoorOrWindow" then

        self:setActionAnim("RemoveBarricade")
        self:setAnimVariable("RemoveBarricade", "CrowbarMid")
        if self.character:isTimedActionInstant() then return end

        BB_CS_Utils.DelayFunction(function()
            BB_CS_Utils.TryPlaySoundClip(self.character, BB_CS_PryUtils.GetProperSound(self.priableObject, false))
        end, 35, true)
    
    elseif self.typeTimeAction == "pryVehicleDoor" then

        self:setActionAnim("RemoveBarricade")
        self:setAnimVariable("RemoveBarricade", "CrowbarMid")
        if self.character:isTimedActionInstant() then return end

        BB_CS_Utils.DelayFunction(function()
            BB_CS_Utils.TryPlaySoundClip(self.character, "MetalBarHit")
        end, 35, true)
    end
end

function BB_CS_PryTimedAction:stop()

    ISBaseTimedAction.stop(self)

    if self.typeTimeAction == "pryDoorOrWindow" then
        BB_CS_Utils.TryStopSoundClip(self.character, BB_CS_PryUtils.GetProperSound(self.priableObject, false))

    elseif self.typeTimeAction == "pryVehicleDoor" then
        BB_CS_Utils.TryStopSoundClip(self.character, "MetalBarHit")
    end
end

function BB_CS_PryTimedAction:perform()

    if self.typeTimeAction == "pryDoorOrWindow" then --[[@cast self.priableObject IsoDoor]]

        BB_CS_Utils.TirePlayer(self.character, 0.07)
        BB_CS_Utils.TryStopSoundClip(self.character, BB_CS_PryUtils.GetProperSound(self.priableObject, false))

        if BB_CS_PryUtils.PrySuccessfully(self.character, 0) == true then
            BB_CS_Server.PryDoorOrWindowOpen(self.worldObjects, self.priableObject, self.character)
            tryReturnTool(self.character, self.container)
        else
            self.character:Say(getText("IGUI_CS_PryFail"))
            self.character:getXp():AddXP(Perks.Strength, 4)

            if BB_CS_PryUtils.GetProperSound(self.priableObject, true) == "Wooden" then
                BB_CS_Utils.TryPlaySoundClip(self.character, "BreakLockOnWindow")
            else
                BB_CS_Utils.TryPlaySoundClip(self.character, "MetalBarBreak")
            end
        end
    end

    if self.typeTimeAction == "pryVehicleDoor" then --[[@cast self.priableObject VehiclePart]]

        BB_CS_Utils.TirePlayer(self.character, 0.1)
        BB_CS_Utils.TryStopSoundClip(self.character, "MetalBarHit")
        
        if BB_CS_PryUtils.PrySuccessfully(self.character, 20) then
            self.priableObject:getDoor():setLocked(false)
            --TODO:? self.priableObject:getDoor():setLockBroken(false)
            local isTrunk = self.priableObjectID == "TrunkDoor" or self.priableObjectID == "DoorRear"
            if isTrunk then
                -- properly update the vehicle
                ISTimedActionQueue.add(ISOpenVehicleDoor:new(self.character, self.vehicle, self.priableObject))
            else
                -- needed to be done manually to avoid bugging out the doors
                --self.priableObject:getDoor():setOpen(true)
                self.vehicle:transmitPartDoor(self.priableObject)
                BB_CS_Utils.TryPlaySoundClip(self.character, "VehicleDoorOpen")
            end

            self.character:getXp():AddXP(Perks.Strength, 10)
            tryReturnTool(self.character, self.container)
        else
            self.character:Say(getText("IGUI_CS_PryFail"))
            BB_CS_Utils.TryPlaySoundClip(self.character, "MetalBarBreak")
            self.character:getXp():AddXP(Perks.Strength, 3)

            if SandboxVars.CommonSense.ShatterVehicleWindows and (ZombRand(100)+1 <= SandboxVars.CommonSense.WindowShatterChance) then
                
                local vehiclePart = self.vehicle:getClosestWindow(self.character)
                local window = vehiclePart and vehiclePart:getWindow()
                if window and not window:isOpen() and not window:isDestroyed() then
                    window:damage(window:getHealth())
                end
            end
        end
    end

    ISBaseTimedAction.perform(self)
end


---@param worldObjects IsoObject[]
---@param priableObject IsoDoor
---@param character IsoPlayer
---@param container ItemContainer?
---@param time number
---@return BB_CS_PryTimedAction
function BB_CS_PryTimedAction:PryDoorOrWindow(worldObjects, priableObject, character, container, time)

    ---@diagnostic disable: inject-field
    local action = ISBaseTimedAction.new(self, character)
    action.typeTimeAction = "pryDoorOrWindow"
    action.worldObjects = worldObjects
    action.priableObject = priableObject
    action.character = character
    action.container = container
    action.stopOnWalk = true
    action.stopOnRun = true
    action.maxTime = time
    action.fromHotbar = false

    if action.character:isTimedActionInstant() then action.maxTime = 1 end
    return action
end

---@param vehicle BaseVehicle
---@param priableObject VehiclePart
---@param character IsoPlayer
---@param container ItemContainer?
---@param time number
---@return BB_CS_PryTimedAction
function BB_CS_PryTimedAction:PryVehicleDoor(vehicle, priableObject, character, container, time)

    ---@diagnostic disable: inject-field
    local action = ISBaseTimedAction.new(self, character)
    action.typeTimeAction = "pryVehicleDoor"
    action.vehicle = vehicle
    action.vehicleID = vehicle:getId()
    action.priableObject = priableObject
    action.priableObjectID = priableObject:getId()
    action.character = character
    action.container = container
    action.stopOnWalk = true
    action.stopOnRun = true
    action.maxTime = time
    action.fromHotbar = false

    if action.character:isTimedActionInstant() then action.maxTime = 1 end
    return action
end

return BB_CS_PryTimedAction