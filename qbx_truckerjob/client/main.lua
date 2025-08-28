local debugMode = GetConvarInt('qbx_truckerjob:debug', 0) == 1

local function debugPrint(...)
    if debugMode then
        print('[qbx_truckerjob][client]', ...)
    end
end

local PlayerData = {}
local PlayerJob = {}
local initialized = false

local function setInitState()
    initialized = true
end

local function initializePlayerData()
    if GetResourceState('qbx_core') == 'started' and QBX then
        PlayerData = QBX.PlayerData or {}
        PlayerJob = PlayerData.job or {}
        return true
    end
    return false
end

local function notify(message, ntype)
    ntype = ntype or 'inform'
    local usedQbx = false
    if GetResourceState('qbx_core') == 'started' and exports and exports.qbx_core then
        local ok, err = pcall(function()
            exports.qbx_core:Notify(message, ntype)
        end)
        if not ok then
            debugPrint('QBX Notify failed:', err)
        else
            usedQbx = true
        end
    end
    if not usedQbx then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(tostring(message))
        EndTextCommandThefeedPostTicker(false, true)
    end
end

local function createElements()
    -- placeholder for NPCs, targets, blips setup
    debugPrint('createElements called')
end

local function safeInitialization()
    CreateThread(function()
        while GetResourceState('qbx_core') ~= 'started' do
            Wait(500)
        end
        -- give core a moment to finish booting
        Wait(1500)
        if initializePlayerData() then
            debugPrint('QBX initialized successfully')
        else
            debugPrint('QBX not available, running in limited mode')
        end
        setInitState()
        createElements()
    end)
end

safeInitialization()

-- Events to keep PlayerData in sync when available
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    initializePlayerData()
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(job)
    PlayerJob = job
end)

-- Debug commands
RegisterCommand('truckernui', function()
    SendNUIMessage({ action = 'open' })
    SetNuiFocus(true, true)
end, false)

RegisterCommand('truckerdebug', function()
    debugPrint('initialized =', initialized)
    debugPrint('QBX present =', QBX ~= nil)
    debugPrint('PlayerData keys =', PlayerData and json.encode({
        hasJob = PlayerData.job ~= nil,
        cid = PlayerData.citizenid,
    }))
    notify('Trucker debug printed to console', 'inform')
end, false)

RegisterNUICallback('close', function(_, cb)
    SetNuiFocus(false, false)
    cb(1)
end)

