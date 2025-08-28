-- ============================================================================
-- FILE: client/utils.lua
-- Utility functions for qbx_truckerjob
-- ============================================================================

local Utils = {}

-- Cached natives for performance
local GetEntityCoords = GetEntityCoords
local GetVehicleDoorAngleRatio = GetVehicleDoorAngleRatio
local GetOffsetFromEntityInWorldCoords = GetOffsetFromEntityInWorldCoords
local DoesBlipExist = DoesBlipExist
local RemoveBlip = RemoveBlip
local AddBlipForCoord = AddBlipForCoord
local SetBlipRoute = SetBlipRoute
local ClearAllBlipRoutes = ClearAllBlipRoutes
local SetBlipColour = SetBlipColour
local SetBlipRouteColour = SetBlipRouteColour
local SetBlipSprite = SetBlipSprite
local SetBlipDisplay = SetBlipDisplay
local SetBlipScale = SetBlipScale
local SetBlipAsShortRange = SetBlipAsShortRange
local BeginTextCommandSetBlipName = BeginTextCommandSetBlipName
local AddTextComponentSubstringPlayerName = AddTextComponentSubstringPlayerName
local EndTextCommandSetBlipName = EndTextCommandSetBlipName
local GetVehiclePedIsIn = GetVehiclePedIsIn
local NetToVeh = NetToVeh
local GetEntityModel = GetEntityModel
local DeleteVehicle = DeleteVehicle
local SetVehicleEngineOn = SetVehicleEngineOn
local ClearPedTasks = ClearPedTasks
local CreatePed = CreatePed
local GetHashKey = GetHashKey
local SetVehicleDoorOpen = SetVehicleDoorOpen
local TaskVehicleDriveToCoord = TaskVehicleDriveToCoord
local SetPedIntoVehicle = SetPedIntoVehicle
local IsPedInVehicle = IsPedInVehicle
local NetworkRequestControlOfEntity = NetworkRequestControlOfEntity
local SetEntityAsMissionEntity = SetEntityAsMissionEntity
local DeleteEntity = DeleteEntity
local DoesEntityExist = DoesEntityExist
local IsModelValid = IsModelValid
local GetPlayerServerId = GetPlayerServerId
local PlayerId = PlayerId
local IsPedInAnyVehicle = IsPedInAnyVehicle
local GetClosestVehicle = GetClosestVehicle
local GetVehicleNumberPlateText = GetVehicleNumberPlateText
local GetPedInVehicleSeat = GetPedInVehicleSeat
local PlayerPedId = PlayerPedId

-- Attach cached natives to Utils table
Utils.GetEntityCoords = GetEntityCoords
Utils.GetVehicleDoorAngleRatio = GetVehicleDoorAngleRatio
Utils.GetOffsetFromEntityInWorldCoords = GetOffsetFromEntityInWorldCoords
Utils.DoesBlipExist = DoesBlipExist
Utils.RemoveBlip = RemoveBlip
Utils.AddBlipForCoord = AddBlipForCoord
Utils.SetBlipRoute = SetBlipRoute
Utils.ClearAllBlipRoutes = ClearAllBlipRoutes
Utils.SetBlipColour = SetBlipColour
Utils.SetBlipRouteColour = SetBlipRouteColour
Utils.SetBlipSprite = SetBlipSprite
Utils.SetBlipDisplay = SetBlipDisplay
Utils.SetBlipScale = SetBlipScale
Utils.SetBlipAsShortRange = SetBlipAsShortRange
Utils.BeginTextCommandSetBlipName = BeginTextCommandSetBlipName
Utils.AddTextComponentSubstringPlayerName = AddTextComponentSubstringPlayerName
Utils.EndTextCommandSetBlipName = EndTextCommandSetBlipName
Utils.GetVehiclePedIsIn = GetVehiclePedIsIn
Utils.NetToVeh = NetToVeh
Utils.GetEntityModel = GetEntityModel
Utils.DeleteVehicle = DeleteVehicle
Utils.SetVehicleEngineOn = SetVehicleEngineOn
Utils.ClearPedTasks = ClearPedTasks
Utils.CreatePed = CreatePed
Utils.GetHashKey = GetHashKey
Utils.SetVehicleDoorOpen = SetVehicleDoorOpen
Utils.TaskVehicleDriveToCoord = TaskVehicleDriveToCoord
Utils.SetPedIntoVehicle = SetPedIntoVehicle
Utils.IsPedInVehicle = IsPedInVehicle
Utils.NetworkRequestControlOfEntity = NetworkRequestControlOfEntity
Utils.SetEntityAsMissionEntity = SetEntityAsMissionEntity
Utils.DeleteEntity = DeleteEntity
Utils.DoesEntityExist = DoesEntityExist
Utils.IsModelValid = IsModelValid
Utils.GetPlayerServerId = GetPlayerServerId
Utils.PlayerId = PlayerId
Utils.IsPedInAnyVehicle = IsPedInAnyVehicle
Utils.GetClosestVehicle = GetClosestVehicle
Utils.GetVehicleNumberPlateText = GetVehicleNumberPlateText
Utils.GetPedInVehicleSeat = GetPedInVehicleSeat
Utils.PlayerPedId = PlayerPedId

-- Pre-calculated locale strings
Utils.localeStrings = {
    error_no_driver           = "You need to be the driver to return the vehicle",
    error_vehicle_not_correct = "This is not the correct vehicle",
    error_backdoors_not_open  = "Back doors are not open",
    error_too_far_from_trunk  = "Too far from trunk",
    error_cancelled           = "Action cancelled",
    error_get_out_vehicle     = "Get out of the vehicle first",
    error_too_far_from_delivery = "Too far from delivery point",
    error_vehicle_already_out = "Vehicle already out",
    info_pickup_paycheck      = "Pickup Paycheck",
    info_store_vehicle        = "Store Vehicle",
    info_vehicles             = "Vehicles",
    info_deliver_to_store     = "Deliver to store",
    mission_job_completed     = "Job completed",
    mission_store_reached     = "Store reached",
    mission_another_box       = "Another box",
    mission_return_to_station = "Return to station",
    mission_goto_next_point   = "Go to next point",
    menu_header               = "Delivery Services",
    npc_talk                  = "Talk to Manager",
    npc_name                  = "Delivery Coordinator",
    grab_box                  = "Grab Box",
    deliver_box               = "Deliver Box",
    return_vehicle            = "Return Vehicle"
}

-- ========== Utility functions ==========

function Utils.isPlayerJobTrucker()
    -- Allow everyone (side job), no restriction
    return true
end

function Utils.notify(message, type)
    -- Try QBX notification first
    if GetResourceState('qbx_core') == 'started' and exports and exports.qbx_core then
        local ok, err = pcall(function()
            exports.qbx_core:Notify(message, type or "primary")
        end)
        if not ok then
            Utils.debugPrint("⚠️ QBX Notify failed:", err)
        end
    end

    -- Always fallback
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(tostring(message))
    EndTextCommandThefeedPostTicker(false, true)
end

function Utils.debugPrint(...)
    -- Check for config existence
    local config = nil
    if GetResourceState('qbx_truckerjob') == 'started' then
        local ok, result = pcall(function()
            return require 'config.client'
        end)
        if ok then config = result end
    end
    
    if config and config.debug then
        print("[qbx_truckerjob DEBUG]", ...)
    end
end

function Utils.isTruckerVehicle(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then return false end
    
    local ok, sharedConfig = pcall(function()
        return require 'config.shared'
    end)
    
    if not ok or not sharedConfig or not sharedConfig.vehicles then return false end
    
    local model = GetEntityModel(vehicle)
    return sharedConfig.vehicles[model] ~= nil
end

function Utils.safeDeleteVehicle(vehicle)
    if DoesEntityExist(vehicle) then
        NetworkRequestControlOfEntity(vehicle)
        SetEntityAsMissionEntity(vehicle, true, true)
        DeleteVehicle(vehicle)
    end
end

function Utils.areBackDoorsOpen(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then return false end
    local model = GetEntityModel(vehicle)
    
    local ok, sharedConfig = pcall(function()
        return require 'config.shared'
    end)
    
    local doorIds = {2, 3, 5} -- Default door IDs
    if ok and sharedConfig and sharedConfig.truckDoors and sharedConfig.truckDoors[model] then
        doorIds = sharedConfig.truckDoors[model]
    end

    for _, doorId in ipairs(doorIds) do
        if GetVehicleDoorAngleRatio(vehicle, doorId) > 0.0 then
            return true
        end
    end
    return false
end

function Utils.openTrunkDoors(vehicle)
    if not vehicle or not DoesEntityExist(vehicle) then return end
    local model = GetEntityModel(vehicle)
    
    local ok, sharedConfig = pcall(function()
        return require 'config.shared'
    end)
    
    local doorIds = {2, 3, 5} -- Default door IDs
    if ok and sharedConfig and sharedConfig.truckDoors and sharedConfig.truckDoors[model] then
        doorIds = sharedConfig.truckDoors[model]
    end

    for _, doorId in ipairs(doorIds) do
        SetVehicleDoorOpen(vehicle, doorId, false, false)
    end
end

function Utils.initializePlayerData()
    if GetResourceState('qbx_core') == 'started' and QBX then
        return QBX.PlayerData or {}, (QBX.PlayerData and QBX.PlayerData.job) or {}
    end
    return {}, {}
end

return Utils