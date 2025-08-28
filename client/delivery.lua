-- ============================================================================
-- FILE: client/delivery.lua (FIXED VERSION)
-- ============================================================================
local Utils = require 'client.utils'
local Delivery = {}

-- State variables
local currentLocation = {}
local hasBox = false
local isDelivering = false
local completedDeliveries = 0
local totalDeliveries = 0
local deliveryTimeout = 0
local currentBlip = 0
local locations = {}

function Delivery.grabBox(vehicle)
    local ped = Utils.PlayerPedId()
    
    if Utils.IsPedInAnyVehicle(ped, false) then
        Utils.notify(Utils.localeStrings.error_get_out_vehicle, 'error')
        return false
    end

    local playerCoords = Utils.GetEntityCoords(ped)
    
    if not vehicle then
        vehicle = Utils.GetClosestVehicle(playerCoords.x, playerCoords.y, playerCoords.z, 5.0, 0, 71)
    end
    
    if not vehicle or not Utils.DoesEntityExist(vehicle) then
        Utils.debugPrint("No vehicle found nearby")
        Utils.notify(Utils.localeStrings.error_vehicle_not_correct, 'error')
        return false
    end
    
    if not Utils.isTruckerVehicle(vehicle) then
        Utils.notify(Utils.localeStrings.error_vehicle_not_correct, 'error')
        return false
    end

    if not Utils.areBackDoorsOpen(vehicle) then
        Utils.openTrunkDoors(vehicle)
        Wait(500)
        if not Utils.areBackDoorsOpen(vehicle) then
            Utils.notify(Utils.localeStrings.error_backdoors_not_open, 'error')
            return false
        end
    end

    local pedCoords = Utils.GetEntityCoords(ped)
    local trunkCoords = Utils.GetOffsetFromEntityInWorldCoords(vehicle, 0, -2.5, 0)
    local distance = #(pedCoords - trunkCoords)
    
    local sharedConfig = require 'config.shared'
    if distance > (sharedConfig.boxGrab and sharedConfig.boxGrab.maxDistance or 3.0) then
        Utils.notify(Utils.localeStrings.error_too_far_from_trunk, 'error')
        return false
    end

    if lib and lib.progressCircle then
        local success = lib.progressCircle({
            duration = sharedConfig.boxGrab and sharedConfig.boxGrab.grabTime or 2000,
            position = 'bottom',
            useWhileDead = false,
            canCancel = true,
            disable = {
                car = true,
                mouse = false,
                combat = true,
                move = true,
            },
            anim = sharedConfig.animations and sharedConfig.animations.grabBox or {
                dict = 'anim@gangops@facility@servers@',
                clip = 'hotwire'
            },
        })
        
        if success then
            local emoteCommand = sharedConfig.animations and sharedConfig.animations.boxEmote or 'box'
            if exports and exports.scully_emotemenu then
                exports.scully_emotemenu:playEmoteByCommand(emoteCommand)
            end
            hasBox = true

            deliveryTimeout = GetGameTimer() + (sharedConfig.boxGrab and sharedConfig.boxGrab.timeout or 300000)
            Utils.notify(Utils.localeStrings.info_deliver_to_store or "Deliver the box to the store.", 'info')

            CreateThread(function()
                while hasBox and GetGameTimer() < deliveryTimeout do
                    Wait(1000)
                end
                
                if hasBox then
                    Utils.notify('Delivery timed out. Return to the truck to get another box.', 'error')
                    if exports and exports.scully_emotemenu then
                        exports.scully_emotemenu:cancelEmote()
                    end
                    Utils.ClearPedTasks(ped)
                    hasBox = false
                end
            end)
            return true
        else
            Utils.notify(Utils.localeStrings.error_cancelled or "Action cancelled.", 'error')
            Utils.ClearPedTasks(ped)
            return false
        end
    else
        -- Fallback progress system
        hasBox = true
        Utils.notify(Utils.localeStrings.info_deliver_to_store or "Deliver the box to the store.", 'info')
        return true
    end
end

function Delivery.deliver(onComplete, onNewLocationCallback)
    if isDelivering then 
        Utils.debugPrint("⚠️ Delivery already in progress")
        return false 
    end
    isDelivering = true

    local ped = Utils.PlayerPedId()

    -- Vehicle check
    if Utils.IsPedInAnyVehicle(ped, false) then
        Utils.notify("Get out of your vehicle first to deliver", "error")
        isDelivering = false
        return false
    end

    -- Box check
    if not hasBox then
        Utils.notify("You don't have a box to deliver", "error")
        isDelivering = false
        return false
    end

    -- Location check
    if not currentLocation or not currentLocation.coords then
        Utils.notify("No delivery location set", "error")
        isDelivering = false
        return false
    end

    -- Distance check
    local playerCoords = Utils.GetEntityCoords(ped)
    local deliveryCoords = currentLocation.coords
    local distance = #(playerCoords - vector3(deliveryCoords.x, deliveryCoords.y, deliveryCoords.z))

    Utils.debugPrint(("Distance check: %.2fm"):format(distance))

    if distance > 5.0 then
        Utils.notify("Too far from the delivery point", "error")
        isDelivering = false
        return false
    end

    -- Delivery progress
    Utils.debugPrint("Starting delivery sequence...")

    local deliveryTime = (currentLocation and currentLocation.deliveryTime) or 3000
    local sharedConfig = require 'config.shared'
    if sharedConfig.boxGrab and sharedConfig.boxGrab.deliveryTime then
        deliveryTime = sharedConfig.boxGrab.deliveryTime
    end
    
    local success = true

    if lib and lib.progressCircle then
        success = lib.progressCircle({
            duration = deliveryTime,
            label = 'Delivering package...',
            position = 'bottom',
            useWhileDead = false,
            canCancel = true,
            disable = { car = true, mouse = false, combat = true, move = true },
            anim = { dict = 'anim@gangops@facility@servers@', clip = 'hotwire', flag = 1 },
        })
    else
        Citizen.Wait(deliveryTime)
    end

    if not success then
        Utils.notify("Delivery cancelled", "error")
        Utils.ClearPedTasks(ped)
        isDelivering = false
        return false
    end

    -- Finish animation
    if exports and exports.scully_emotemenu then
        exports.scully_emotemenu:cancelEmote()
    end
    Utils.ClearPedTasks(ped)

    hasBox = false
    isDelivering = false

    -- Update counters
    currentLocation.currentCount = (currentLocation.currentCount or 0) + 1
    completedDeliveries = completedDeliveries + 1

    TriggerServerEvent('qbx_truckerjob:server:recordDrop')

    Utils.debugPrint(("Delivered: %d/%d at %s"):format(currentLocation.currentCount, currentLocation.dropCount, currentLocation.storeLabel))
    Utils.notify(("Package delivered! %d/%d here"):format(currentLocation.currentCount, currentLocation.dropCount), "success")

    -- Update NUI with delivery progress
    if _G.NUI then
        _G.NUI.updateDeliveryProgress({
            currentLocation = currentLocation,
            completedDeliveries = completedDeliveries,
            totalDeliveries = totalDeliveries
        })
    end

    -- Batch complete
    if currentLocation.currentCount >= currentLocation.dropCount then
        Utils.debugPrint("Location completed:", currentLocation.storeLabel)
        Utils.notify("Delivery batch completed!", "success")

        -- Cleanup current location
        Delivery.cleanupCurrentLocation()
        currentLocation = {}

        -- All deliveries done?
        if completedDeliveries >= totalDeliveries then
            Utils.notify("All deliveries complete! Return to depot.", "success")
            if onComplete then onComplete() end
        else
            Citizen.CreateThread(function()
                Citizen.Wait(1000)
                Utils.debugPrint("Requesting next delivery...")

                if lib and lib.callback then
                    local newLocationIndex, newDrop = lib.callback.await('qbx_truckerjob:server:getNewTask', false, 5000)
                    if newLocationIndex and newLocationIndex > 0 then
                        Utils.notify("New delivery assigned", "info")
                        Delivery.getNewLocation(newLocationIndex, newDrop)
                    else
                        Utils.notify("No more tasks, return to depot", "success")
                        if onComplete then onComplete() end
                    end
                else
                    Utils.notify("Could not request next delivery", "error")
                    if onComplete then onComplete() end
                end
            end)
        end
    end

    return true
end

function Delivery.cleanupCurrentLocation()
    -- Remove blips
    if Utils.DoesBlipExist(currentBlip) then
        Utils.RemoveBlip(currentBlip)
        Utils.ClearAllBlipRoutes()
        currentBlip = 0
    end

    -- Cleanup current location
    if currentLocation.zoneCombo and currentLocation.zoneCombo.remove then
        currentLocation.zoneCombo:remove()
    end

    if currentLocation.npcPed and Utils.DoesEntityExist(currentLocation.npcPed) then
        if exports and exports.ox_target then
            exports.ox_target:removeLocalEntity(currentLocation.npcPed, 'deliver_box_npc')
        end
        Utils.DeleteEntity(currentLocation.npcPed)
    end
end

function Delivery.spawnDeliveryNPC(store)
    local npcModel = Utils.GetHashKey(store.npcModel or "s_m_m_trucker_01")
    RequestModel(npcModel)
    
    local timeout = 0
    while not HasModelLoaded(npcModel) and timeout < 5000 do
        timeout = timeout + 100
        Citizen.Wait(100)
    end

    if HasModelLoaded(npcModel) then
        local npcPed = Utils.CreatePed(4, npcModel, store.coords.x, store.coords.y, store.coords.z, store.rotation or 0.0, false, true)
        
        if Utils.DoesEntityExist(npcPed) then
            FreezeEntityPosition(npcPed, true)
            SetEntityInvincible(npcPed, true)
            SetBlockingOfNonTemporaryEvents(npcPed, true)
            currentLocation.npcPed = npcPed

            if exports and exports.ox_target then
                exports.ox_target:addLocalEntity(npcPed, {
                    name = 'deliver_box_npc',
                    icon = 'fas fa-box',
                    label = ('Deliver to %s'):format(currentLocation.storeLabel),
                    distance = 2.5,
                    onSelect = function()
                        local ped = Utils.PlayerPedId()
                        if Utils.IsPedInAnyVehicle(ped, false) then
                            Utils.notify("Get out of your vehicle first", "error")
                            return
                        end
                        if not hasBox then
                            Utils.notify("You need to grab a box from your truck first", "error")
                            return
                        end
                        Delivery.deliver()
                    end,
                    canInteract = function()
                        local ped = Utils.PlayerPedId()
                        return not Utils.IsPedInAnyVehicle(ped, false) and hasBox
                    end
                })
            end
        end
    end
end

function Delivery.createDeliveryBlip(store)
    currentBlip = Utils.AddBlipForCoord(store.coords.x, store.coords.y, store.coords.z)
    
    if currentLocation.type == "house" then
        Utils.SetBlipSprite(currentBlip, 40)
        Utils.SetBlipColour(currentBlip, 5)
    else
        Utils.SetBlipSprite(currentBlip, 52)
        Utils.SetBlipColour(currentBlip, 2)
    end
    
    Utils.SetBlipRoute(currentBlip, true)
    Utils.SetBlipRouteColour(currentBlip, 2)
    Utils.SetBlipScale(currentBlip, 0.9)
    Utils.SetBlipDisplay(currentBlip, 4)
    Utils.BeginTextCommandSetBlipName("STRING")
    Utils.AddTextComponentSubstringPlayerName(currentLocation.storeLabel)
    Utils.EndTextCommandSetBlipName(currentBlip)
end

function Delivery.getNewLocation(locationIndex, drop)
    Utils.debugPrint("=== GET NEW LOCATION DEBUG ===")
    Utils.debugPrint("Location Index:", locationIndex, "Drop Count:", drop)
    
    local sharedConfig = require 'config.shared'
    
    -- Validate inputs
    if not locationIndex or locationIndex <= 0 then
        Utils.debugPrint("Invalid location index:", locationIndex)
        Utils.notify("Invalid delivery location index", "error")
        return false
    end

    if not sharedConfig.deliveries then
        Utils.debugPrint("No deliveries config found")
        Utils.notify("Delivery configuration not found", "error")
        return false
    end

    -- Get location from pool based on server assignment
    local pid = Utils.GetPlayerServerId(Utils.PlayerId())
    local playerLocations = locations[pid]
    
    if not playerLocations or not playerLocations.pool then
        Utils.debugPrint("No player location pool found")
        Utils.notify("Location pool not initialized", "error")
        return false
    end
    
    local poolEntry = playerLocations.pool[locationIndex]
    if not poolEntry then
        Utils.debugPrint("Pool entry not found at index:", locationIndex)
        Utils.notify("Invalid pool entry", "error")
        return false
    end
    
    local store = nil
    local storeType = poolEntry.type
    
    -- Get location from appropriate config section
    if storeType == "store" and sharedConfig.deliveries.stores then
        store = sharedConfig.deliveries.stores[poolEntry.index]
    elseif storeType == "house" and sharedConfig.deliveries.houses then
        store = sharedConfig.deliveries.houses[poolEntry.index]
    end
    
    if not store or not store.coords then
        Utils.debugPrint("Store not found or missing coords")
        Utils.notify("Invalid delivery location", "error")
        return false
    end

    -- Cleanup previous location
    Delivery.cleanupCurrentLocation()

    -- Set new location state
    local dropCount = drop or (storeType == "house" and 1 or 3)
    currentLocation = {
        dropCount = dropCount,
        currentCount = 0,
        storeLabel = store.label or "Delivery Location",
        coords = store.coords,
        type = storeType,
        npcPed = nil
    }

    Utils.debugPrint(("New location set: %s | Type: %s | DropCount: %d"):format(currentLocation.storeLabel, currentLocation.type, currentLocation.dropCount))

    -- Spawn delivery NPC
    Delivery.spawnDeliveryNPC(store)
    
    -- Create delivery blip
    Delivery.createDeliveryBlip(store)

    Utils.notify(("New delivery: %s (%d boxes)"):format(currentLocation.storeLabel, currentLocation.dropCount), "success")
    
    Utils.debugPrint("Location setup complete")
    return true
end

function Delivery.assignDelivery(poolIndex, boxCount)
    local pid = Utils.GetPlayerServerId(Utils.PlayerId())
    local playerLocations = locations[pid]

    Utils.debugPrint("=== ASSIGN DELIVERY DEBUG ===")
    Utils.debugPrint("Player ID:", pid)
    Utils.debugPrint("Pool Index:", poolIndex)
    Utils.debugPrint("Box Count:", boxCount)

    if not playerLocations or not playerLocations.pool then
        Utils.debugPrint("No player location pool found")
        Utils.notify("Location pool not initialized", "error")
        return false
    end

    local delivery = playerLocations.pool[poolIndex]
    if not delivery then
        Utils.debugPrint("Invalid delivery data at pool index:", poolIndex)
        Utils.notify("No valid delivery data found", "error")
        return false
    end

    return Delivery.getNewLocation(poolIndex, boxCount)
end

function Delivery.createDepotReturnBlip()
    local sharedConfig = require 'config.shared'
    if not sharedConfig.locations or not sharedConfig.locations.vehicle then
        Utils.notify("Depot location not configured", "error")
        return
    end
    
    local depotCoords = sharedConfig.locations.vehicle.coords
    if Utils.DoesBlipExist(currentBlip) then
        Utils.RemoveBlip(currentBlip)
        Utils.ClearAllBlipRoutes()
        currentBlip = 0
    end

    currentBlip = Utils.AddBlipForCoord(depotCoords.x, depotCoords.y, depotCoords.z)
    Utils.SetBlipSprite(currentBlip, 50)
    Utils.SetBlipColour(currentBlip, 5)
    Utils.SetBlipScale(currentBlip, 0.9)
    Utils.BeginTextCommandSetBlipName("STRING")
    Utils.AddTextComponentSubstringPlayerName("Return Van to Depot")
    Utils.EndTextCommandSetBlipName(currentBlip)

    Utils.SetBlipRoute(currentBlip, true)
    Utils.SetBlipRouteColour(currentBlip, 5)
end

-- Getters and setters
function Delivery.hasBox()
    return hasBox
end

function Delivery.setHasBox(value)
    hasBox = value
end

function Delivery.getCurrentLocation()
    return currentLocation
end

function Delivery.getCompletedDeliveries()
    return completedDeliveries
end

function Delivery.getTotalDeliveries()
    return totalDeliveries
end

function Delivery.setTotalDeliveries(total)
    totalDeliveries = total
end

function Delivery.setPlayerLocations(playerId, pool)
    locations[playerId] = locations[playerId] or {}
    locations[playerId].pool = pool
end

function Delivery.cleanup()
    -- Cleanup current location
    Delivery.cleanupCurrentLocation()

    -- Reset state
    currentLocation = {}
    hasBox = false
    isDelivering = false
    completedDeliveries = 0
    totalDeliveries = 0
    deliveryTimeout = 0
    locations = {}
end

return Delivery