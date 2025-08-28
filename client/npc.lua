-- ============================================================================
-- FILE: client/npc.lua  
-- ============================================================================

local Utils = require 'client.utils'
local NPC = {}

-- State variables
local npcPed = nil
local rentalNpcPed = nil
local npcSpawned = false
local rentalNpcSpawned = false

function NPC.createMain(onTalkCallback, onGarageCallback)
    if npcSpawned or (npcPed and Utils.DoesEntityExist(npcPed)) then 
        Utils.debugPrint("NPC already exists, skipping creation")
        return 
    end
    
    local ok, sharedConfig = pcall(function()
        return require 'config.shared'
    end)
    
    if not ok or not sharedConfig or not sharedConfig.locations or not sharedConfig.locations.npc then
        Utils.debugPrint("❌ NPC configuration not found, using default values")
        sharedConfig = {
            locations = {
                npc = {
                    model = 's_m_m_trucker_01',
                    coords = vector3(129.6644, -3220.2898, 5.8576),
                    heading = 1.1093
                }
            }
        }
    end
    
    local npcConfig = sharedConfig.locations.npc
    local model = Utils.GetHashKey(npcConfig.model)
    
    if not Utils.IsModelValid(model) then
        Utils.debugPrint("❌ Invalid NPC model:", npcConfig.model)
        return
    end
    
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 10000 do
        timeout = timeout + 100
        Citizen.Wait(100)
    end
    
    if not HasModelLoaded(model) then
        Utils.debugPrint("❌ Failed to load NPC model after 10 seconds:", npcConfig.model)
        return
    end
    
    local coords = npcConfig.coords
    if type(coords) == "table" and coords.x and coords.y and coords.z then
        npcPed = Utils.CreatePed(0, model, coords.x, coords.y, coords.z - 1, npcConfig.heading or 0.0, false, false)
    elseif type(coords) == "vector3" then
        npcPed = Utils.CreatePed(0, model, coords.x, coords.y, coords.z - 1, npcConfig.heading or 0.0, false, false)
    else
        Utils.debugPrint("❌ Invalid NPC coordinates format")
        return
    end
    
    if not npcPed or not Utils.DoesEntityExist(npcPed) then
        Utils.debugPrint("❌ Failed to create NPC entity")
        return
    end
    
    Utils.SetEntityAsMissionEntity(npcPed, true, true)
    SetBlockingOfNonTemporaryEvents(npcPed, true)
    SetPedFleeAttributes(npcPed, 0, 0)
    SetPedCombatAttributes(npcPed, 17, 1)
    SetPedRandomComponentVariation(npcPed, 0)
    SetPedRandomProps(npcPed)
    FreezeEntityPosition(npcPed, true)
    SetEntityInvincible(npcPed, true)
    
    if exports and exports.ox_target then
        exports.ox_target:addLocalEntity(npcPed, {
            {
                name = 'trucker_npc_talk',
                icon = 'fas fa-comments',
                label = Utils.localeStrings.npc_talk,
                distance = 3.0,
                onSelect = function()
                    if onTalkCallback then onTalkCallback() end
                end,
                canInteract = function()
                    local ped = Utils.PlayerPedId()
                    return not Utils.IsPedInAnyVehicle(ped, false)
                end
            },
            {
                name = 'trucker_npc_garage',
                icon = 'fas fa-truck',
                label = "🚛 Vehicle Garage",
                distance = 3.0,
                onSelect = function()
                    if onGarageCallback then onGarageCallback() end
                end,
                canInteract = function()
                    local ped = Utils.PlayerPedId()
                    return not Utils.IsPedInAnyVehicle(ped, false)
                end
            }
        })
        Utils.debugPrint("✅ NPC target interactions added successfully")
    else
        Utils.debugPrint("⚠️ ox_target not available, NPC interactions disabled")
    end
    
    npcSpawned = true
    Utils.debugPrint("✅ Main NPC created successfully at", coords.x, coords.y, coords.z)
end

function NPC.createRental()
    if rentalNpcSpawned or (rentalNpcPed and Utils.DoesEntityExist(rentalNpcPed)) then 
        Utils.debugPrint("Rental NPC already exists, skipping creation")
        return 
    end
    
    local ok, sharedConfig = pcall(function()
        return require 'config.shared'
    end)
    
    local rentalNpcConfig = {
        model = 's_m_m_autoshop_02',
        coords = vector3(130.0339, -3178.6028, 5.8960),
        heading = 176.9028
    }
    
    if ok and sharedConfig and sharedConfig.locations and sharedConfig.locations.rentalNpc then
        rentalNpcConfig = sharedConfig.locations.rentalNpc
    end
    
    local model = Utils.GetHashKey(rentalNpcConfig.model)
    
    if not Utils.IsModelValid(model) then
        Utils.debugPrint("❌ Invalid rental NPC model:", rentalNpcConfig.model)
        return
    end
    
    RequestModel(model)
    local timeout = 0
    while not HasModelLoaded(model) and timeout < 10000 do
        timeout = timeout + 100
        Citizen.Wait(100)
    end
    
    if not HasModelLoaded(model) then
        Utils.debugPrint("❌ Failed to load rental NPC model after 10 seconds")
        return
    end
    
    local coords = rentalNpcConfig.coords
    rentalNpcPed = Utils.CreatePed(0, model, coords.x, coords.y, coords.z - 1, rentalNpcConfig.heading or 0.0, false, false)
    
    if not Utils.DoesEntityExist(rentalNpcPed) then
        Utils.debugPrint("❌ Failed to create rental NPC entity")
        return
    end
    
    Utils.SetEntityAsMissionEntity(rentalNpcPed, true, true)
    SetBlockingOfNonTemporaryEvents(rentalNpcPed, true)
    SetPedFleeAttributes(rentalNpcPed, 0, 0)
    SetPedCombatAttributes(rentalNpcPed, 17, 1)
    SetPedRandomComponentVariation(rentalNpcPed, 0)
    SetPedRandomProps(rentalNpcPed)
    FreezeEntityPosition(rentalNpcPed, true)
    SetEntityInvincible(rentalNpcPed, true)
    
    rentalNpcSpawned = true
    Utils.debugPrint("✅ Rental NPC created successfully at", coords.x, coords.y, coords.z)
end

function NPC.deleteAll()
    if npcPed and Utils.DoesEntityExist(npcPed) then
        if exports and exports.ox_target then
            exports.ox_target:removeLocalEntity(npcPed, {'trucker_npc_talk', 'trucker_npc_garage'})
        end
        Utils.DeleteEntity(npcPed)
        npcPed = nil
        Utils.debugPrint("✅ Main NPC deleted")
    end
    npcSpawned = false
    
    if rentalNpcPed and Utils.DoesEntityExist(rentalNpcPed) then
        if exports and exports.ox_target then
            exports.ox_target:removeLocalEntity(rentalNpcPed, 'trucker_return_npc')
        end
        Utils.DeleteEntity(rentalNpcPed)
        rentalNpcPed = nil
        Utils.debugPrint("✅ Rental NPC deleted")
    end
    rentalNpcSpawned = false
    
    Utils.debugPrint("🧹 All NPCs cleaned up")
end

return NPC