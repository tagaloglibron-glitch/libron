-- ============================================================================
-- FILE: client/main.lua (FIXED VERSION)
-- ============================================================================

-- Import modules
local Utils = require 'client.utils'
local NUI = require 'client.nui'
local NPC = require 'client.npc'
local Vehicle = require 'client.vehicle'
local Delivery = require 'client.delivery'

-- Configuration imports
local config = require 'config.client'
local sharedConfig = require 'config.shared'

-- Main state variables
local jobActive = false
local PlayerData = {}
local PlayerJob = {}
local currentZones = {}
local truckVehBlip = 0
local truckerBlip = 0
local returningToStation = false
local returningToDepot = false

-- Initialize Player Data safely
local function initializePlayerData()
    PlayerData, PlayerJob = Utils.initializePlayerData()
    if PlayerData then
        Utils.debugPrint("✅ QBX initialized successfully")
        return true
    else
        Utils.debugPrint("⚠️ QBX not available, running in limited mode")
        return false
    end
end

-- Create main zones and targets
local function createMainTarget()
    local location = sharedConfig.locations and sharedConfig.locations.main
    if not location then
        Utils.debugPrint("Main location configuration not found")
        return
    end
    
    if exports and exports.ox_target then
        currentZones[#currentZones + 1] = exports.ox_target:addBoxZone({
            coords = location.coords,
            size = location.size,
            rotation = location.rotation,
            debug = config.debug,
            options = {
                {
                    name = location.label,
                    onSelect = function()
                        getPaid()
                    end,
                    icon = location.icon,
                    label = location.label,
                    distance = 2,
                    canInteract = function() return true end
                }
            }
        })
    end
end

local function createMainZone()
    local location = sharedConfig.locations and sharedConfig.locations.main
    if not location then
        Utils.debugPrint("Main location configuration not found")
        return
    end

    if lib and lib.zones then
        local zone = lib.zones.sphere({
            coords = location.coords,
            radius = location.markerRadius or 2.0,
            debug = location.debug
        })

        local innerZone = lib.zones.sphere({
            coords = location.coords,
            radius = location.interactionsRadius or 1.5,
            debug = location.debug
        })

        local marker = lib.marker.new({
            coords = location.coords,
            type = location.markerType or 1,
            height = 0.2,
            width = 0.3
        })

        function zone:inside()
            marker:draw()
        end

        function innerZone:onEnter()
            if not lib.isTextUIOpen() then
                lib.showTextUI(Utils.localeStrings.info_pickup_paycheck)
            end
        end

        function innerZone:inside()
            if IsControlJustPressed(0, 38) then
                getPaid()
            end
        end

        function innerZone:onExit()
            local isOpen, currentText = lib.isTextUIOpen()
            if isOpen and currentText == Utils.localeStrings.info_pickup_paycheck then
                lib.hideTextUI()
            end
        end

        currentZones[#currentZones + 1] = zone
        currentZones[#currentZones + 1] = innerZone
    end
end

local createMain = config.useTarget and createMainTarget or createMainZone

-- Main functions
local function getPaid()
    TriggerServerEvent('qbx_truckerjob:server:getPaid')
end

local function removeElements()
    Utils.ClearAllBlipRoutes()
    
    local blips = {truckVehBlip, truckerBlip}
    for _, blip in ipairs(blips) do
        if blip and Utils.DoesBlipExist(blip) then
            Utils.RemoveBlip(blip)
        end
    end
    
    truckVehBlip = 0
    truckerBlip = 0

    for _, zone in ipairs(currentZones) do
        if zone and zone.remove then
            zone:remove()
        end
    end

    currentZones = {}
end

local function createElement(location, spriteId)
    if not location or not location.coords then
        Utils.debugPrint("Location is nil or missing coords for createElement")
        return 0
    end

    local element = Utils.AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
    Utils.SetBlipSprite(element, spriteId)
    Utils.SetBlipDisplay(element, 4)
    Utils.SetBlipScale(element, 0.6)
    Utils.SetBlipAsShortRange(element, true)
    Utils.SetBlipColour(element, 5)
    Utils.BeginTextCommandSetBlipName('STRING')
    Utils.AddTextComponentSubstringPlayerName(location.label or "Unknown")
    Utils.EndTextCommandSetBlipName(element)

    return element
end

local function createElements()
    if not sharedConfig.locations then
        Utils.debugPrint("Locations configuration not found")
        return
    end

    if sharedConfig.locations.vehicle then
        truckVehBlip = createElement(sharedConfig.locations.vehicle, 326)
    end
    
    if sharedConfig.locations.main then
        truckerBlip = createElement(sharedConfig.locations.main, 479)
    end

    createMain()
    
    -- Create NPCs with callbacks
    NPC.createRental(function()
        Vehicle.return({
            totalDeliveries = Delivery.getTotalDeliveries(),
            completedDeliveries = Delivery.getCompletedDeliveries()
        }, function()
            setInitState()
        end)
    end)
    
    NPC.createMain(function()
        NUI.open({
            active = jobActive,
            currentLocation = Delivery.getCurrentLocation(),
            completedDeliveries = Delivery.getCompletedDeliveries(),
            totalDeliveries = Delivery.getTotalDeliveries()
        }, {
            canRentVehicle = true,
            canReturnVehicle = jobActive,
            fromNPC = true
        })
    end, function()
        openMenuGarage()
    end)
end

local function openMenuGarage()
    if jobActive then
        Utils.notify(Utils.localeStrings.error_vehicle_already_out, 'error')
        return
    end
    
    if not sharedConfig.vehicles then
        Utils.notify("No vehicles configured", 'error')
        return
    end
    
    local truckMenu = {}
    for modelHash, vehicleName in pairs(sharedConfig.vehicles) do
        truckMenu[#truckMenu + 1] = {
            title = vehicleName,
            event = 'qbx_truckerjob:client:spawnVehicle',
            args = modelHash
        }
    end

    if lib and lib.registerContext then
        lib.registerContext({
            id = 'trucker_veh_menu',
            title = Utils.localeStrings.menu_header,
            options = truckMenu
        })

        lib.showContext('trucker_veh_menu')
    else
        -- Fallback to NUI
        NUI.open({
            active = jobActive,
            currentLocation = Delivery.getCurrentLocation(),
            completedDeliveries = Delivery.getCompletedDeliveries(),
            totalDeliveries = Delivery.getTotalDeliveries()
        }, {
            canRentVehicle = true,
            canReturnVehicle = jobActive,
            fromNPC = true
        })
    end
end

local function setInitState()
    removeElements()
    NPC.deleteAll()
    Delivery.cleanup()
    Vehicle.cleanup()
    
    jobActive = false
    returningToStation = false
    returningToDepot = false
    
    -- Close NUI
    if NUI.isOpen() then
        NUI.close()
    end
end

-- Safe initialization with QBX availability check
local function safeInitialization()
    Citizen.CreateThread(function()
        -- Wait for QBX to be available
        while GetResourceState('qbx_core') ~= 'started' do
            Citizen.Wait(1000)
        end
        
        -- Wait a bit more for QBX to fully initialize
        Citizen.Wait(2000)
        
        -- Initialize player data
        initializePlayerData()
        
        -- Initialize the system
        setInitState()
        createElements()
    end)
end

-- Setup NUI callbacks
NUI.setupCallbacks({
    rentVehicle = function(vehicleModel)
        if jobActive then
            NUI.sendNotification(Utils.localeStrings.error_vehicle_already_out, "error")
            return 'error'
        end
        
        -- Trigger server-side bail payment
        TriggerServerEvent('qbx_truckerjob:server:doBail', vehicleModel)
        return 'ok'
    end,
    
    getJobInfo = function()
        NUI.updateJobStatus({
            active = jobActive,
            currentLocation = Delivery.getCurrentLocation(),
            completedDeliveries = Delivery.getCompletedDeliveries(),
            totalDeliveries = Delivery.getTotalDeliveries()
        })
    end,
    
    returnVehicle = function()
        Vehicle.return({
            totalDeliveries = Delivery.getTotalDeliveries(),
            completedDeliveries = Delivery.getCompletedDeliveries()
        }, function()
            setInitState()
        end)
    end,
    
    collectPaycheck = function()
        getPaid()
    end,
    
    getStatistics = function()
        return {
            totalBoxes = Delivery.getCompletedDeliveries() * 3,
            totalEarned = Delivery.getCompletedDeliveries() * 250,
            totalTime = 0,
            totalTrips = Delivery.getCompletedDeliveries()
        }
    end,

    updateSettings = function(settings)
        Utils.debugPrint("Settings updated:", json.encode(settings))
        -- Save settings to client storage if needed
    end,

    requestNPCInteraction = function(action)
        if action == "rent" then
            NUI.updatePermissions({
                canRentVehicle = true,
                canReturnVehicle = jobActive,
                fromNPC = true
            })
        elseif action == "return" then
            NUI.updatePermissions({
                canRentVehicle = false,
                canReturnVehicle = true,
                fromNPC = true
            })
        end
    end
})

-- Event handlers
AddEventHandler('onResourceStart', function(resource)
    if resource ~= GetCurrentResourceName() then return end
    safeInitialization()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    initializePlayerData()
    setInitState()
    createElements()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
    setInitState()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerJob = JobInfo or {}
    removeElements()
    NPC.deleteAll()

    local currentLocation = Delivery.getCurrentLocation()
    if currentLocation and currentLocation.zoneCombo and currentLocation.zoneCombo.remove then
        currentLocation.zoneCombo:remove()
    end

    createElements()
end)

-- Enhanced vehicle spawn event
RegisterNetEvent('qbx_truckerjob:client:spawnVehicle', function(modelHash)
    if jobActive then
        Utils.notify(Utils.localeStrings.error_vehicle_already_out, 'error')
        return
    end

    Vehicle.spawn(modelHash, function(vehicle, plate)
        Vehicle.setCurrentPlate(plate)
        Delivery.setHasBox(false)
        
        local currentLocation = Delivery.getCurrentLocation()
        if currentLocation and currentLocation.blip and Utils.DoesBlipExist(currentLocation.blip) then
            Utils.SetBlipRoute(currentLocation.blip, false)
            Utils.RemoveBlip(currentLocation.blip)
        end

        local totalDeliveries = math.random(20, 30)
        Delivery.setTotalDeliveries(totalDeliveries)
        jobActive = true

        -- Update NUI with new job status
        NUI.updateJobStatus({
            active = jobActive,
            currentLocation = Delivery.getCurrentLocation(),
            completedDeliveries = Delivery.getCompletedDeliveries(),
            totalDeliveries = Delivery.getTotalDeliveries()
        })

        -- Update permissions
        NUI.updatePermissions({
            canRentVehicle = false,
            canReturnVehicle = true,
            fromNPC = false
        })

        -- Notify about delivery count
        Citizen.SetTimeout(20000, function()
            Utils.notify(("Deliveries Today: %d"):format(totalDeliveries), "inform")
        end)

        -- Set up box grabbing target
        Vehicle.addBoxGrabTarget(vehicle, function(veh)
            Delivery.grabBox(veh)
        end)

        -- Get first delivery assignment
        Citizen.CreateThread(function()
            Citizen.Wait(5000)
            
            if lib and lib.callback then
                local poolIndex, boxCount, pool = lib.callback.await('qbx_truckerjob:server:getNewTask', false, true)

                if pool then
                    local pid = Utils.GetPlayerServerId(Utils.PlayerId())
                    Delivery.setPlayerLocations(pid, pool)
                end

                if poolIndex and boxCount and poolIndex > 0 then
                    Delivery.assignDelivery(poolIndex, boxCount)
                    
                    -- Update NUI with current delivery
                    NUI.updateJobStatus({
                        active = jobActive,
                        currentLocation = Delivery.getCurrentLocation(),
                        completedDeliveries = Delivery.getCompletedDeliveries(),
                        totalDeliveries = Delivery.getTotalDeliveries()
                    })
                else
                    Utils.notify("No delivery locations available.", "error")
                end
            else
                Utils.notify("Callback system not available", "error")
            end
        end)
    end)
end)

-- Client event for rental response
RegisterNetEvent('qbx_truckerjob:client:rentalResponse', function(response)
    if response.success then
        Utils.notify(response.message, 'success')
        -- Vehicle will be spawned by the spawnVehicle event
    else
        Utils.notify(response.message, 'error')
        NUI.sendNotification(response.message, 'error')
    end
end)

AddEventHandler('baseevents:leftVehicle', function(vehicle, seat, displayName, netId)
    if jobActive then
        Vehicle.onPlayerExit(vehicle)
    end
end)

-- Debug commands
RegisterCommand('truckernui', function()
    NUI.open({
        active = jobActive,
        currentLocation = Delivery.getCurrentLocation(),
        completedDeliveries = Delivery.getCompletedDeliveries(),
        totalDeliveries = Delivery.getTotalDeliveries()
    }, {
        canRentVehicle = not jobActive,
        canReturnVehicle = jobActive,
        fromNPC = true
    })
end, false)

RegisterCommand('truckerdebug', function()
    local ped = Utils.PlayerPedId()
    local playerCoords = Utils.GetEntityCoords(ped)
    local vehicle = Utils.GetClosestVehicle(playerCoords.x, playerCoords.y, playerCoords.z, 5.0, 0, 71)
    
    Utils.debugPrint("=== TRUCKER DEBUG ===")
    Utils.debugPrint("Has box:", Delivery.hasBox())
    Utils.debugPrint("Job active:", jobActive)
    Utils.debugPrint("Total deliveries:", Delivery.getTotalDeliveries())
    Utils.debugPrint("Completed deliveries:", Delivery.getCompletedDeliveries())
    Utils.debugPrint("Current plate:", Vehicle.getCurrentPlate())
    Utils.debugPrint("Returning to depot:", returningToDepot)
    Utils.debugPrint("NUI Open:", NUI.isOpen())
    
    -- Additional debug info...
    local currentLocation = Delivery.getCurrentLocation()
    if currentLocation and currentLocation.coords then
        Utils.debugPrint("=== CURRENT LOCATION DEBUG ===")
        Utils.debugPrint("Current location:", currentLocation.storeLabel)
        Utils.debugPrint("Drop count:", currentLocation.dropCount)
        Utils.debugPrint("Current count:", currentLocation.currentCount)
        Utils.debugPrint("Location type:", currentLocation.type)
        
        local distance = #(playerCoords - vector3(currentLocation.coords.x, currentLocation.coords.y, currentLocation.coords.z))
        Utils.debugPrint("Distance to delivery:", distance)
    else
        Utils.debugPrint("No current location set")
    end
end, false)

RegisterCommand('truckercheckloc', function(source, args)
    if not args[1] then
        Utils.debugPrint("Usage: /truckercheckloc <index>")
        return
    end
    
    local index = tonumber(args[1])
    if not index then
        Utils.debugPrint("Invalid index provided")
        return
    end
    
    Utils.debugPrint("=== CHECKING LOCATION INDEX", index, "===")
    
    -- Check stores
    if sharedConfig.deliveries and sharedConfig.deliveries.stores then
        local store = sharedConfig.deliveries.stores[index]
        if store then
            Utils.debugPrint("Store found:")
            Utils.debugPrint("  Label:", store.label or "No label")
            Utils.debugPrint("  Coords:", store.coords and json.encode(store.coords) or "No coords")
            Utils.debugPrint("  NPC Model:", store.npcModel or "Default")
        else
            Utils.debugPrint("No store at index", index, "/ Max stores:", #sharedConfig.deliveries.stores)
        end
    end
    
    -- Check houses
    if sharedConfig.deliveries and sharedConfig.deliveries.houses then
        local house = sharedConfig.deliveries.houses[index]
        if house then
            Utils.debugPrint("House found:")
            Utils.debugPrint("  Label:", house.label or "No label") 
            Utils.debugPrint("  Coords:", house.coords and json.encode(house.coords) or "No coords")
            Utils.debugPrint("  NPC Model:", house.npcModel or "Default")
        else
            Utils.debugPrint("No house at index", index, "/ Max houses:", #sharedConfig.deliveries.houses)
        end
    end
end, false)

-- Initialize when script starts (safe version)
Citizen.CreateThread(function()
    Wait(1000)
    
    -- Check if we're starting standalone or if QBX is already running
    if GetResourceState('qbx_core') == 'started' then
        safeInitialization()
    else
        Utils.debugPrint("⚠️ Waiting for QBX Core to start...")
        -- QBX will trigger safeInitialization when it starts
    end
end)