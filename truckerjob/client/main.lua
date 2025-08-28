local config = require 'config.client'
local sharedConfig = require 'config.shared'

local currentPlate
local jobActive = false
local totalDeliveries = 0
local completedDeliveries = 0
local nuiOpen = false

-- cache
local PlayerId = PlayerId
local PlayerPedId = PlayerPedId
local GetPlayerServerId = GetPlayerServerId

-- Forward decl for functions coming from user's script structure (server provides these events)
local function openNUI()
	if nuiOpen then return end
	nuiOpen = true
	SetNuiFocus(true, true)
	SendNUIMessage({ action = 'open', resource = GetCurrentResourceName(), state = { jobActive = jobActive, totalDeliveries = totalDeliveries, completedDeliveries = completedDeliveries } })
end

local function closeNUI()
	if not nuiOpen then return end
	nuiOpen = false
	SetNuiFocus(false, false)
	SendNUIMessage({ action = 'close' })
end

local function updateNUI()
	if not nuiOpen then return end
	SendNUIMessage({ action = 'update', state = { jobActive = jobActive, totalDeliveries = totalDeliveries, completedDeliveries = completedDeliveries } })
end

-- Map F6 to toggle UI
CreateThread(function()
	while true do
		Wait(0)
		if IsControlJustPressed(0, 167) then -- F6
			if nuiOpen then closeNUI() else openNUI() end
		end
	end
end)

-- NUI callbacks
RegisterNUICallback('nuiClosed', function(_, cb)
	closeNUI()
	cb(1)
end)

RegisterNUICallback('rentVehicle', function(_, cb)
	-- open vehicle list in context menu or spawn directly first available
	if lib and lib.registerContext and sharedConfig.vehicles then
		local opts = {}
		for modelHash, vehicleName in pairs(sharedConfig.vehicles) do
			table.insert(opts, { title = vehicleName, event = 'qbx_truckerjob:client:spawnVehicle', args = modelHash })
		end
		lib.registerContext({ id = 'trucker_veh_menu', title = 'Vehicles', options = opts })
		lib.showContext('trucker_veh_menu')
	else
		TriggerEvent('qbx_truckerjob:client:spawnVehicle', GetHashKey('mule'))
	end
	cb(1)
end)

RegisterNUICallback('returnVehicle', function(_, cb)
	TriggerEvent('qbx_truckerjob:client:returnVehicleFromNui')
	cb(1)
end)

RegisterNUICallback('getPaycheck', function(_, cb)
	TriggerServerEvent('qbx_truckerjob:server:getPaid')
	cb(1)
end)

RegisterNUICallback('startJob', function(_, cb)
	if jobActive then cb(1) return end
	jobActive = true
	completedDeliveries = 0
	totalDeliveries = math.random(6, 10)
	updateNUI()
	cb(1)
end)

RegisterNUICallback('stopJob', function(_, cb)
	if not jobActive then cb(1) return end
	jobActive = false
	TriggerServerEvent('qbx_truckerjob:server:getPaid')
	updateNUI()
	cb(1)
end)

-- Support return even when not inside vehicle; server-side already validates
RegisterNetEvent('qbx_truckerjob:client:returnVehicleFromNui', function()
	TriggerServerEvent('qbx_truckerjob:server:returnVehicle')
	jobActive = false
	updateNUI()
end)

-- Hook into spawnVehicle to capture plate and set active
RegisterNetEvent('qbx_truckerjob:client:spawnVehicle', function(modelHash)
	if lib and lib.callback then
		local netId, plate = lib.callback.await('qbx_truckerjob:server:spawnVehicle', false, modelHash)
		if not netId then return end
		currentPlate = plate
		jobActive = true
		completedDeliveries = 0
		totalDeliveries = math.random(8, 14)
		updateNUI()
	end
end)

-- Auto-stop job on disconnect is handled server-side with playerDropped; we ensure local flags clear on unload
AddEventHandler('QBCore:Client:OnPlayerUnload', function()
	jobActive = false
	currentPlate = nil
	completedDeliveries = 0
	totalDeliveries = 0
	updateNUI()
end)

-- External state sync events from your longer client script (optional)
RegisterNetEvent('qbx_truckerjob:client:updateCounters', function(completed, total)
	completedDeliveries = completed or completedDeliveries
	totalDeliveries = total or totalDeliveries
	updateNUI()
end)