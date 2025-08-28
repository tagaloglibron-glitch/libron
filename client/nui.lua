-- ============================================================================
-- FILE: client/nui.lua (ENHANCED MODERN VERSION)
-- ============================================================================

local Utils = require 'client.utils'
local NUI = {}

-- State variables
local nuiOpen = false
local currentData = {}

-- Helper: Get vehicles from shared config
local function getVehiclesList()
    local vehicles = {}
    local sharedConfig = require 'config.shared'

    if sharedConfig and sharedConfig.vehicles then
        for modelHash, vehicleName in pairs(sharedConfig.vehicles) do
            vehicles[#vehicles+1] = {
                name = vehicleName,
                model = modelHash,
                price = 500,
                capacity = "Medium",
                efficiency = "Good",
                durability = "High",
                image = "truck.png" -- Default image
            }
        end
    else
        Utils.debugPrint("⚠️ No vehicles found in shared config")
    end

    return vehicles
end

function NUI.open(jobData, permissions)
    if nuiOpen then 
        NUI.updateJobStatus(jobData)
        return 
    end

    local playerData, money = {}, 0

    -- Get player data safely
    if GetResourceState('qbx_core') == 'started' then
        local player = exports.qbx_core:GetPlayer(GetPlayerServerId(PlayerId()))
        if player and player.PlayerData then
            playerData = player.PlayerData
            if playerData.money then
                local cash = tonumber(playerData.money.cash) or 0
                local bank = tonumber(playerData.money.bank) or 0
                money = cash + bank
            end
        end
    end

    currentData = {
        playerData = {
            money = money,
            completedDeliveries = jobData.completedDeliveries or 0,
            totalDeliveries = jobData.totalDeliveries or 0
        },
        vehicles = getVehiclesList(),
        jobStatus = {
            active = jobData.active or false,
            currentLocation = jobData.currentLocation or {},
            completedDeliveries = jobData.completedDeliveries or 0,
            totalDeliveries = jobData.totalDeliveries or 0
        },
        permissions = permissions or {
            canRentVehicle = false,
            canReturnVehicle = false,
            fromNPC = false
        }
    }

    nuiOpen = true
    SetNuiFocus(true, true)

    SendNUIMessage({
        action = "openNUI",
        data = currentData
    })

    Utils.debugPrint("✅ NUI opened successfully")
end

function NUI.close()
    if not nuiOpen then return end
    
    nuiOpen = false
    SetNuiFocus(false, false)
    
    SendNUIMessage({ 
        action = "closeNUI" 
    })
    
    Utils.debugPrint("✅ NUI closed successfully")
end

function NUI.updateJobStatus(jobData)
    if not nuiOpen then return end
    
    currentData.jobStatus = {
        active = jobData.active or false,
        currentLocation = jobData.currentLocation or {},
        completedDeliveries = jobData.completedDeliveries or 0,
        totalDeliveries = jobData.totalDeliveries or 0
    }
    
    SendNUIMessage({
        action = "updateJobStatus",
        data = currentData.jobStatus
    })
    
    Utils.debugPrint("✅ Job status updated in NUI")
end

function NUI.updateDeliveryProgress(deliveryData)
    if not nuiOpen then return end
    
    SendNUIMessage({
        action = "updateDeliveryProgress",
        data = deliveryData
    })
    
    Utils.debugPrint("✅ Delivery progress updated in NUI")
end

function NUI.updatePermissions(permissions)
    if not nuiOpen then return end
    
    currentData.permissions = permissions or currentData.permissions
    
    SendNUIMessage({
        action = "updatePermissions",
        data = currentData.permissions
    })
    
    Utils.debugPrint("✅ Permissions updated in NUI")
end

function NUI.sendNotification(message, type, duration)
    SendNUIMessage({
        action = "showNotification",
        message = tostring(message),
        type = type or "info",
        duration = duration or 5000
    })
end

function NUI.isOpen()
    return nuiOpen
end

-- Enhanced NUI Callbacks setup function
function NUI.setupCallbacks(callbacks)
    -- Close NUI
    RegisterNUICallback('closeNUI', function(_, cb)
        NUI.close()
        cb('ok')
    end)

    -- Get vehicles list
    RegisterNUICallback('getVehicles', function(_, cb)
        local vehicles = getVehiclesList()
        SendNUIMessage({
            action = "updateVehicles",
            data = vehicles
        })
        cb({ status = 'ok', vehicles = vehicles })
    end)

    -- Rent vehicle
    RegisterNUICallback('rentVehicle', function(data, cb)
        Utils.debugPrint("🚗 NUI rent vehicle request:", data.vehicleModel)
        
        if not data.vehicleModel then
            cb({ status = 'error', message = 'No vehicle model provided' })
            return
        end
        
        if callbacks.rentVehicle then
            local success, result = pcall(callbacks.rentVehicle, data.vehicleModel)
            if success then
                cb({ status = 'ok', message = 'Vehicle rental initiated' })
            else
                Utils.debugPrint("❌ Rent vehicle callback error:", result)
                cb({ status = 'error', message = 'Failed to rent vehicle' })
            end
        else
            Utils.debugPrint("⚠️ rentVehicle callback not set")
            cb({ status = 'error', message = 'Rental system not available' })
        end
    end)

    -- Get job info
    RegisterNUICallback('getJobInfo', function(_, cb)
        if callbacks.getJobInfo then
            local success, result = pcall(callbacks.getJobInfo)
            if success then
                cb({ status = 'ok' })
            else
                Utils.debugPrint("❌ Get job info error:", result)
                cb({ status = 'error', message = 'Failed to get job info' })
            end
        else
            Utils.debugPrint("⚠️ getJobInfo callback not set")
            cb({ status = 'error', message = 'Job info not available' })
        end
    end)

    -- Return vehicle
    RegisterNUICallback('returnVehicle', function(_, cb)
        Utils.debugPrint("🔄 NUI return vehicle request")
        
        if callbacks.returnVehicle then
            local success, result = pcall(callbacks.returnVehicle)
            if success then
                cb({ status = 'ok', message = 'Vehicle return initiated' })
            else
                Utils.debugPrint("❌ Return vehicle callback error:", result)
                cb({ status = 'error', message = 'Failed to return vehicle' })
            end
        else
            Utils.debugPrint("⚠️ returnVehicle callback not set")
            cb({ status = 'error', message = 'Return system not available' })
        end
    end)

    -- Collect paycheck
    RegisterNUICallback('collectPaycheck', function(_, cb)
        Utils.debugPrint("💰 NUI collect paycheck request")
        
        if callbacks.collectPaycheck then
            local success, result = pcall(callbacks.collectPaycheck)
            if success then
                cb({ status = 'ok', message = 'Paycheck collection initiated' })
            else
                Utils.debugPrint("❌ Collect paycheck callback error:", result)
                cb({ status = 'error', message = 'Failed to collect paycheck' })
            end
        else
            Utils.debugPrint("⚠️ collectPaycheck callback not set")
            cb({ status = 'error', message = 'Paycheck system not available' })
        end
    end)

    -- Get statistics
    RegisterNUICallback('getStatistics', function(_, cb)
        if callbacks.getStatistics then
            local success, stats = pcall(callbacks.getStatistics)
            if success and stats then
                SendNUIMessage({
                    action = "updateStats",
                    data = stats
                })
                cb({ status = 'ok', data = stats })
            else
                Utils.debugPrint("❌ Get statistics error:", stats)
                cb({ status = 'error', message = 'Failed to get statistics' })
            end
        else
            Utils.debugPrint("⚠️ getStatistics callback not set")
            cb({ status = 'error', message = 'Statistics not available' })
        end
    end)

    -- Update settings
    RegisterNUICallback('updateSettings', function(data, cb)
        Utils.debugPrint("⚙️ Settings updated:", json.encode(data))
        
        if callbacks.updateSettings then
            local success, result = pcall(callbacks.updateSettings, data)
            if success then
                cb({ status = 'ok', message = 'Settings updated' })
            else
                Utils.debugPrint("❌ Update settings error:", result)
                cb({ status = 'error', message = 'Failed to update settings' })
            end
        else
            cb({ status = 'ok', message = 'Settings saved locally' })
        end
    end)

    -- Request NPC interaction
    RegisterNUICallback('requestNPCInteraction', function(data, cb)
        Utils.debugPrint("🤝 NUI NPC interaction request:", data.action)
        
        if callbacks.requestNPCInteraction then
            local success, result = pcall(callbacks.requestNPCInteraction, data.action)
            if success then
                cb({ status = 'ok', message = 'NPC interaction initiated' })
            else
                Utils.debugPrint("❌ NPC interaction error:", result)
                cb({ status = 'error', message = 'Failed to interact with NPC' })
            end
        else
            cb({ status = 'error', message = 'NPC interaction not available' })
        end
    end)

    -- Debug callback
    RegisterNUICallback('debug', function(data, cb)
        Utils.debugPrint("🐛 NUI Debug:", json.encode(data))
        cb({ status = 'ok', message = 'Debug info logged' })
    end)

    Utils.debugPrint("✅ NUI callbacks registered successfully")
end

-- Utility functions
function NUI.getCurrentData()
    return currentData
end

function NUI.updatePlayerMoney(money)
    if currentData.playerData then
        currentData.playerData.money = money
        
        if nuiOpen then
            SendNUIMessage({
                action = "updatePlayerData",
                data = { money = money }
            })
        end
    end
end

function NUI.showError(message)
    NUI.sendNotification(message, "error", 5000)
end

function NUI.showSuccess(message)
    NUI.sendNotification(message, "success", 3000)
end

function NUI.showWarning(message)
    NUI.sendNotification(message, "warning", 4000)
end

function NUI.showInfo(message)
    NUI.sendNotification(message, "info", 3000)
end

-- Export globally
_G.NUI = NUI

return NUI