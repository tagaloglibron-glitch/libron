-- ============================================================================  
-- FILE: client/vehicle.lua  
-- ============================================================================  

local Utils = require 'client.utils'
local Vehicle = {}

-- State variables
local driverNPC = nil
local currentPlate = nil

-- Spawn a vehicle
function Vehicle.spawn(modelHash, onSuccess)
    RequestModel(modelHash)
    local timeout = 0
    while not HasModelLoaded(modelHash) and timeout < 5000 do
        timeout = timeout + 100
        Citizen.Wait(100)
    end

    if not HasModelLoaded(modelHash) then
        Utils.notify("Failed to load vehicle model", "error")
        return false
    end

    -- Progress bar if available
    local success = true
    if lib and lib.progressBar then
        success = lib.progressBar({
            duration = 2000,
            label = 'Preparing your delivery van...',
            useWhileDead = false,
            canCancel = false,
            disable = { car=true, move=true, combat=true }
        })
    end
    if not success then return false end

    if not lib or not lib.callback then
        Utils.notify("Callback system not available", "error")
        return false
    end

    local netId, plate = lib.callback.await('qbx_truckerjob:server:spawnVehicle', false, modelHash)
    if not netId then
        Utils.notify("Failed to spawn vehicle", "error")
        return false
    end

    currentPlate = plate
    local vehicle = nil
    for i = 1, 20 do
        vehicle = Utils.NetToVeh(netId)
        if Utils.DoesEntityExist(vehicle) then break end
        Wait(100)
    end

    if not vehicle or not Utils.DoesEntityExist(vehicle) then
        Utils.notify("Vehicle spawn failed.", "error")
        return false
    end

    Utils.SetVehicleEngineOn(vehicle, true, true, false)

    -- Open trunk doors and add box target
    Citizen.SetTimeout(3000, function()
        Utils.openTrunkDoors(vehicle)
        Vehicle.addBoxGrabTarget(vehicle)
    end)

    if onSuccess then onSuccess(vehicle, plate) end
    return true
end

-- Return the player's vehicle
function Vehicle.returnVehicle(jobData, onSuccess)
    local ped = Utils.PlayerPedId()
    local vehicle = Utils.GetVehiclePedIsIn(ped, false)

    if vehicle and Utils.DoesEntityExist(vehicle) then
        if Utils.GetPedInVehicleSeat(vehicle, -1) ~= ped then
            Utils.notify(Utils.localeStrings.error_no_driver, 'error')
            return false
        end
        if not Utils.isTruckerVehicle(vehicle) then
            Utils.notify(Utils.localeStrings.error_vehicle_not_correct, 'error')
            return false
        end

        Utils.safeDeleteVehicle(vehicle)
        TriggerServerEvent('qbx_truckerjob:server:returnVehicle')
    end

    -- Pay for deliveries if applicable
    if jobData and jobData.completedDeliveries and jobData.totalDeliveries then
        local basePay = 200
        local pay = math.floor(jobData.completedDeliveries * basePay)
        TriggerServerEvent('qbx_truckerjob:server:getPaid', pay, jobData.completedDeliveries, jobData.totalDeliveries)

        if jobData.completedDeliveries >= jobData.totalDeliveries then
            Utils.notify(("All deliveries completed! You earned $%d"):format(pay), 'success')
        else
            Utils.notify(("Partial deliveries: %d/%d. Earned $%d"):format(jobData.completedDeliveries, jobData.totalDeliveries, pay), 'inform')
        end
    else
        Utils.notify("Vehicle returned. No deliveries completed.", 'inform')
    end

    Utils.ClearAllBlipRoutes()
    currentPlate = nil

    if onSuccess then onSuccess() end
    return true
end

-- Create a driver NPC to return vehicle
function Vehicle.createDriverNPC(vehicle)
    if not vehicle or not Utils.DoesEntityExist(vehicle) then return end

    -- Clean up previous NPC
    if driverNPC and Utils.DoesEntityExist(driverNPC) then
        Utils.DeleteEntity(driverNPC)
        driverNPC = nil
    end

    local driverModel = Utils.GetHashKey('s_m_m_trucker_01')
    RequestModel(driverModel)
    local timeout = 0
    while not HasModelLoaded(driverModel) and timeout < 5000 do
        timeout = timeout + 100
        Citizen.Wait(100)
    end
    if not HasModelLoaded(driverModel) then return end

    local coords = Utils.GetEntityCoords(vehicle)
    driverNPC = Utils.CreatePed(4, driverModel, coords.x, coords.y, coords.z, 0.0, true, true)
    if not driverNPC then return end

    Utils.SetPedIntoVehicle(driverNPC, vehicle, -1)
    SetBlockingOfNonTemporaryEvents(driverNPC, true)
    SetPedKeepTask(driverNPC, true)

    local ok, sharedConfig = pcall(function() return require 'config.shared' end)
    if ok and sharedConfig and sharedConfig.locations and sharedConfig.locations.vehicle then
        local depot = sharedConfig.locations.vehicle.coords
        Utils.TaskVehicleDriveToCoord(driverNPC, vehicle, depot.x, depot.y, depot.z, 20.0, 0, Utils.GetEntityModel(vehicle), 786603, 1.0, -1)

        -- Monitor NPC arrival
        Citizen.CreateThread(function()
            local startTime = GetGameTimer()
            local maxWait = 300000 -- 5 minutes

            while Utils.DoesEntityExist(driverNPC) and Utils.DoesEntityExist(vehicle) do
                local dist = #(Utils.GetEntityCoords(driverNPC) - vector3(depot.x, depot.y, depot.z))
                if dist < 10.0 or (GetGameTimer() - startTime) > maxWait then break end
                Citizen.Wait(5000)
            end

            if Utils.DoesEntityExist(driverNPC) then Utils.DeleteEntity(driverNPC) driverNPC = nil end
            if Utils.DoesEntityExist(vehicle) then Utils.DeleteVehicle(vehicle) end
        end)
    end
end

-- Add target to grab boxes from truck
function Vehicle.addBoxGrabTarget(vehicle, onGrabCallback)
    if exports and exports.ox_target then
        exports.ox_target:addLocalEntity(vehicle, {
            {
                name = 'trucker_grab_box',
                icon = 'fas fa-box',
                label = Utils.localeStrings.grab_box,
                distance = 3.0,
                onSelect = function() if onGrabCallback then onGrabCallback(vehicle) end end,
                canInteract = function() return Utils.areBackDoorsOpen(vehicle) end
            }
        })
    end
end

-- Trigger NPC return when player exits vehicle
function Vehicle.onPlayerExit(vehicle, onExitCallback)
    if Utils.isTruckerVehicle(vehicle) and (not currentPlate or currentPlate == Utils.GetVehicleNumberPlateText(vehicle)) then
        local ped = Utils.PlayerPedId()
        if Utils.GetPedInVehicleSeat(vehicle, -1) == ped then
            Vehicle.createDriverNPC(vehicle)
            Utils.notify("Your vehicle is being returned to the depot by a driver.", "inform")
            if onExitCallback then onExitCallback() end
        end
    end
end

-- Get/Set current plate
function Vehicle.getCurrentPlate() return currentPlate end
function Vehicle.setCurrentPlate(plate) currentPlate = plate end

-- Clean up entities
function Vehicle.cleanup()
    if driverNPC and Utils.DoesEntityExist(driverNPC) then
        Utils.DeleteEntity(driverNPC)
        driverNPC = nil
    end
    currentPlate = nil
end

return Vehicle