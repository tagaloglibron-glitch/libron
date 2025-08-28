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

-- Create main target
local function createMainTarget()
    local location = sharedConfig.locations and sharedConfig.locations.main
    if not location then
        Utils.debugPrint("Main location configuration not found")
        return
    end
end

local createMain = config.useTarget and createMainTarget

-- Main functions
function getPaid()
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

-- ===============================
-- FIXED createElements FUNCTION
-- ===============================
local function createElements()
    if not sharedConfig.locations then
        Utils.debugPrint("Locations configuration not found")
        return
    end

    -- Create blips for vehicle and main location
    if sharedConfig.locations.vehicle then
        truckVehBlip = createElement(sharedConfig.locations.vehicle, 326)
    end

    if sharedConfig.locations.main then
        truckerBlip = createElement(sharedConfig.locations.main, 479)
    end

    -- Setup main target
    createMain()

    -- NPCs
    NPC.createRental(function()
        Vehicle({
            totalDeliveries = Delivery.getTotalDeliveries(),
            completedDeliveries = Delivery.getCompletedDeliveries()
        }, function()
            setInitState()
        end) -- Vehicle.return callback
    end) -- NPC.createRental callback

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
    end, openMenuGarage) -- NPC.createMain callback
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
        local success, error = pcall(function()
            print("[TruckerJob] Starting safe initialization...")
            
            -- Check for core resources
            local coreFound = false
            local attempts = 0
            local maxAttempts = 30 -- 30 seconds max wait
            
            while not coreFound and attempts < maxAttempts do
                if GetResourceState('qbx_core') == 'started' then
                    print("[TruckerJob] QBX Core found!")
                    coreFound = true
                elseif GetResourceState('qb-core') == 'started' then
                    print("[TruckerJob] QB Core found!")
                    coreFound = true
                else
                    attempts = attempts + 1
                    print("[TruckerJob] Waiting for core... attempt", attempts)
                    Citizen.Wait(1000)
                end
            end
            
            if not coreFound then
                print("[TruckerJob] WARNING: No core found, running in standalone mode")
            end
            
            -- Wait a bit more for core to fully initialize
            Citizen.Wait(2000)
            
            -- Initialize player data
            print("[TruckerJob] Initializing player data...")
            initializePlayerData()
            
            -- Initialize the system
            print("[TruckerJob] Setting initial state...")
            setInitState()
            
            print("[TruckerJob] Creating elements...")
            createElements()
            
            print("[TruckerJob] ✅ Initialization completed successfully")
        end)
        
        if not success then
            print("[TruckerJob ERROR] Initialization failed:", error)
        end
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
        Vehicle({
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

-- FIXED F6 Command - Now works properly with all functions
RegisterCommand('truckernui', function()
    local success, error = pcall(function()
        print("[TruckerJob] F6 Command triggered")
        Utils.debugPrint("Opening NUI via F6 command")
        
        -- Check if NUI module is loaded
        if not NUI then
            print("[TruckerJob ERROR] NUI module not found!")
            Utils.notify("NUI system error - check console", "error")
            return
        end
        
        -- Check if Delivery module is loaded
        if not Delivery then
            print("[TruckerJob ERROR] Delivery module not found!")
            Utils.notify("Delivery system error - check console", "error")
            return
        end
        
        print("[TruckerJob] Preparing NUI data...")
        local jobData = {
            active = jobActive,
            currentLocation = Delivery.getCurrentLocation(),
            completedDeliveries = Delivery.getCompletedDeliveries(),
            totalDeliveries = Delivery.getTotalDeliveries()
        }
        
        local permissions = {
            canRentVehicle = true,      -- Allow rental via F6
            canReturnVehicle = true,    -- Allow return via F6 
            fromNPC = false             -- This is via F6, not NPC
        }
        
        print("[TruckerJob] Job Data:", json.encode(jobData))
        print("[TruckerJob] Permissions:", json.encode(permissions))
        
        -- Open NUI with error handling
        print("[TruckerJob] Calling NUI.open...")
        NUI.open(jobData, permissions)
        print("[TruckerJob] NUI.open completed")
        
        Utils.notify("NUI should be opening...", "info")
    end)
    
    if not success then
        print("[TruckerJob ERROR] F6 Command failed:", error)
        Utils.notify("F6 Command failed: " .. tostring(error), "error")
    end
end, false)

-- Add F6 key mapping
RegisterKeyMapping('truckernui', 'Open Trucker Job NUI', 'keyboard', 'F6')

-- Test command for NUI
RegisterCommand('truckertest', function()
    print("[TruckerJob] TEST: Running NUI test...")
    
    -- Test basic NUI message
    SendNUIMessage({
        action = "showNotification",
        message = "NUI Test Message - If you see this, NUI is working!",
        type = "info",
        duration = 5000
    })
    
    -- Test container visibility
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = "openNUI",
        data = {
            playerData = { money = 1000, completedDeliveries = 0, totalDeliveries = 0 },
            vehicles = { { name = "Test Truck", model = "mule", price = 500 } },
            jobStatus = { active = false, currentLocation = {}, completedDeliveries = 0, totalDeliveries = 0 },
            permissions = { canRentVehicle = true, canReturnVehicle = false, fromNPC = false }
        }
    })
    
    print("[TruckerJob] TEST: NUI test messages sent")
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

-- Resource startup debug
print("[TruckerJob] ===========================================")
print("[TruckerJob] 🚛 Enhanced Trucker Job Starting...")
print("[TruckerJob] Version: 2.0.0 with Modern NUI")
print("[TruckerJob] ===========================================")

-- Initialize when script starts (safe version)
Citizen.CreateThread(function()
    print("[TruckerJob] Main thread started, waiting 1 second...")
    Wait(1000)
    
    -- Check resource states
    print("[TruckerJob] Checking resource states...")
    print("[TruckerJob] - qbx_core:", GetResourceState('qbx_core'))
    print("[TruckerJob] - qb-core:", GetResourceState('qb-core'))
    print("[TruckerJob] - ox_lib:", GetResourceState('ox_lib'))
    
    -- Check if we're starting standalone or if core is already running
    if GetResourceState('qbx_core') == 'started' then
        print("[TruckerJob] QBX Core is running, starting initialization...")
        safeInitialization()
    elseif GetResourceState('qb-core') == 'started' then
        print("[TruckerJob] QB Core is running, starting initialization...")
        safeInitialization()
    else
        print("[TruckerJob] ⚠️ No core found, starting anyway...")
        safeInitialization()
    end
end)