local config = require 'config.client'
local sharedConfig = require 'config.shared'

local currentZones = {}
local currentLocation = {}
local currentBlip = 0
local hasBox = false
local truckVehBlip = 0
local truckerBlip = 0
local returningToStation = false
local returningToDepot = false
local currentPlate
local jobActive = false
local jobStarted = false
local deliveryTimeout = 0
local npcPed = nil
local npcSpawned = false
local rentalNpcPed = nil
local rentalNpcSpawned = false
local totalDeliveries = 0
local completedDeliveries = 0
local waitingForNextDelivery = false
local driverNPC = nil
local locations = {}
local isDelivering = false

local PlayerData = QBX and (QBX.PlayerData or {}) or {}
local PlayerJob = PlayerData.job or {}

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

local localeStrings = {
	error_no_driver = "You need to be the driver to return the vehicle",
	error_vehicle_not_correct = "This is not the correct vehicle",
	error_backdoors_not_open = "Back doors are not open",
	error_too_far_from_trunk = "Too far from trunk",
	error_cancelled = "Action cancelled",
	error_get_out_vehicle = "Get out of the vehicle first",
	error_too_far_from_delivery = "Too far from delivery point",
	error_vehicle_already_out = "Vehicle already out",
	info_pickup_paycheck = "Pickup Paycheck",
	info_store_vehicle = "Store Vehicle",
	info_vehicles = "Vehicles",
	info_deliver_to_store = "Deliver to store",
	mission_job_completed = "Job completed",
	mission_store_reached = "Store reached",
	mission_another_box = "Another box",
	mission_return_to_station = "Return to station",
	mission_goto_next_point = "Go to next point",
	menu_header = "Delivery Services",
	npc_talk = "Talk to Manager",
	npc_name = "Delivery Coordinator",
	grab_box = "Grab Box",
	deliver_box = "Deliver Box",
	return_vehicle = "Return Vehicle"
}

local function notify(message, type)
	if exports and exports.qbx_core then
		exports.qbx_core:Notify(message, type)
	else
		BeginTextCommandThefeedPost('STRING')
		AddTextComponentSubstringPlayerName(message)
		EndTextCommandThefeedPostTicker(false, true)
	end
end

local function debugPrint(...)
	if sharedConfig.debug then
		print(...)
	end
end

local function waitForNextDelivery()
	waitingForNextDelivery = true
	notify("Wait for delivery...", "inform")
	Citizen.Wait(60000)
	waitingForNextDelivery = false
	notify("Next delivery location available!", "success")
end

-- NUI helpers
local nuiOpen = false
local function buildUiState()
	local nextLabel, remainingHere, totalHere
	if currentLocation and currentLocation.storeLabel then
		nextLabel = currentLocation.storeLabel
		remainingHere = (currentLocation.dropCount or 0) - (currentLocation.currentCount or 0)
		totalHere = currentLocation.dropCount or 0
	end
	return {
		action = 'state',
		jobActive = jobActive,
		jobStarted = jobStarted,
		hasBox = hasBox,
		completed = completedDeliveries,
		total = totalDeliveries,
		plate = currentPlate,
		nextLabel = nextLabel,
		remainingHere = remainingHere,
		totalHere = totalHere,
		vehicles = sharedConfig.vehicles or {}
	}
end

local function pushUiState()
	SendNUIMessage(buildUiState())
end

local function openNui()
	if nuiOpen then return end
	nuiOpen = true
	SetNuiFocus(true, true)
	SendNUIMessage({ action = 'show' })
	pushUiState()
end

local function closeNui()
	if not nuiOpen then return end
	nuiOpen = false
	SetNuiFocus(false, false)
	SendNUIMessage({ action = 'hide' })
end

RegisterCommand('trucker:menu', function()
	openNui()
end, false)
RegisterKeyMapping('trucker:menu', 'Open Trucker NUI', 'keyboard', 'F6')

RegisterNUICallback('nuiClose', function(_, cb)
	closeNui()
	cb(true)
end)

RegisterNUICallback('nuiStart', function(_, cb)
	if not jobActive then
		notify('Rent a vehicle first', 'error')
		cb(false)
		return
	end
	jobStarted = true
	notify('Job started. You can now deliver.', 'success')
	pushUiState()
	cb(true)
end)

RegisterNUICallback('nuiStop', function(_, cb)
	returnVehicle(true)
	pushUiState()
	cb(true)
end)

RegisterNUICallback('nuiPaycheck', function(_, cb)
	getPaid()
	pushUiState()
	cb(true)
end)

RegisterNUICallback('nuiReturn', function(_, cb)
	returnVehicle(true)
	pushUiState()
	cb(true)
end)

RegisterNUICallback('nuiRent', function(data, cb)
	local model = data and data.model
	if not model then cb(false) return end
	TriggerServerEvent('qbx_truckerjob:server:doBail', model)
	Citizen.SetTimeout(150, pushUiState)
	cb(true)
end)

-- NPC functions (placeholder in this simplified build)
local function createNPC() end
local function createRentalNPC() end
local function deleteNPC() end

local function returnToStation()
	if DoesBlipExist(truckVehBlip) then
		SetBlipRoute(truckVehBlip, true)
		returningToStation = true
	end
end

local function isTruckerVehicle(vehicle)
	if not vehicle or not DoesEntityExist(vehicle) then return false end
	if not sharedConfig.vehicles then return false end
	local model = GetEntityModel(vehicle)
	return sharedConfig.vehicles[model] ~= nil
end

local function removeElements()
	ClearAllBlipRoutes()
	local blips = {truckVehBlip, truckerBlip, currentBlip}
	for _, blip in ipairs(blips) do
		if blip and DoesBlipExist(blip) then RemoveBlip(blip) end
	end
	truckVehBlip = 0
	truckerBlip = 0
	currentBlip = 0
	for _, zone in ipairs(currentZones) do
		if zone and zone.remove then zone:remove() end
	end
	currentZones = {}
end

local function getPaid()
	TriggerServerEvent('qbx_truckerjob:server:getPaid')
	if DoesBlipExist(currentBlip) then
		RemoveBlip(currentBlip)
		ClearAllBlipRoutes()
		currentBlip = 0
	end
end

local function safeDeleteVehicle(vehicle)
	if DoesEntityExist(vehicle) then
		NetworkRequestControlOfEntity(vehicle)
		SetEntityAsMissionEntity(vehicle, true, true)
		DeleteVehicle(vehicle)
	end
end

function returnVehicle(allowOnFoot)
	local ped = PlayerPedId()
	local deletedAny = false
	if IsPedInAnyVehicle(ped, false) then
		local vehicle = GetVehiclePedIsIn(ped, false)
		if GetPedInVehicleSeat(vehicle, -1) ~= ped then
			return notify(localeStrings.error_no_driver, 'error')
		end
		if not isTruckerVehicle(vehicle) then
			return notify(localeStrings.error_vehicle_not_correct, 'error')
		end
		safeDeleteVehicle(vehicle)
		deletedAny = true
	elseif allowOnFoot and currentPlate then
		local pcoords = GetEntityCoords(ped)
		local veh = GetClosestVehicle(pcoords.x, pcoords.y, pcoords.z, 15.0, 0, 71)
		if veh ~= 0 and DoesEntityExist(veh) then
			if GetVehicleNumberPlateText(veh) == currentPlate then
				safeDeleteVehicle(veh)
				deletedAny = true
			end
		end
	end
	TriggerServerEvent('qbx_truckerjob:server:returnVehicle')
	if DoesBlipExist(currentBlip) then
		RemoveBlip(currentBlip)
		ClearAllBlipRoutes()
		currentBlip = 0
	end
	if currentLocation and currentLocation.zoneCombo and currentLocation.zoneCombo.remove then
		currentLocation.zoneCombo:remove()
	end
	if totalDeliveries > 0 and completedDeliveries > 0 then
		local basePay = 200
		local pay = math.floor(completedDeliveries * basePay)
		TriggerServerEvent('qbx_truckerjob:server:getPaid', pay, completedDeliveries, totalDeliveries)
		if completedDeliveries >= totalDeliveries then
			notify((" All deliveries completed! You earned $%d"):format(pay), 'success')
		else
			notify(("Partial deliveries done: %d/%d. You still earned $%d"):format(completedDeliveries, totalDeliveries, pay), 'inform')
		end
	else
		notify(" Vehicle returned but no deliveries were completed.", 'error')
	end
	ClearAllBlipRoutes()
	returningToStation = false
	returningToDepot = false
	jobActive = false
	jobStarted = false
	currentLocation = {}
	hasBox = false
	currentPlate = nil
	totalDeliveries = 0
	completedDeliveries = 0
	waitingForNextDelivery = false
	notify(localeStrings.mission_job_completed, 'success')
	if deletedAny then debugPrint('Vehicle deleted on return') end
	pushUiState()
end

function openMenuGarage()
	openNui()
end

local function createMainTarget() end
local function createMainZone() end
local createMain = config.useTarget and createMainTarget or createMainZone

local function areBackDoorsOpen(vehicle)
	if not vehicle or not DoesEntityExist(vehicle) then return false end
	local model = GetEntityModel(vehicle)
	local doorIds = sharedConfig.truckDoors and sharedConfig.truckDoors[model] or {2, 3, 5}
	for _, doorId in ipairs(doorIds) do
		local angle = GetVehicleDoorAngleRatio(vehicle, doorId)
		if angle > 0.0 then return true end
	end
	return false
end

local function openTrunkDoors(vehicle)
	if not vehicle or not DoesEntityExist(vehicle) then return end
	local model = GetEntityModel(vehicle)
	local doorIds = sharedConfig.truckDoors and sharedConfig.truckDoors[model] or {2, 3, 5}
	for _, doorId in ipairs(doorIds) do
		SetVehicleDoorOpen(vehicle, doorId, false, false)
	end
end

local function getInTrunk()
	if not jobStarted then
		notify('Press Start before delivering.', 'error')
		return
	end
	local ped = PlayerPedId()
	if IsPedInAnyVehicle(ped, false) then
		return notify(localeStrings.error_get_out_vehicle, 'error')
	end
	local playerCoords = GetEntityCoords(ped)
	local vehicle = GetClosestVehicle(playerCoords.x, playerCoords.y, playerCoords.z, 5.0, 0, 71)
	if not vehicle or not DoesEntityExist(vehicle) then
		return notify(localeStrings.error_vehicle_not_correct, 'error')
	end
	local vehiclePlate = GetVehicleNumberPlateText(vehicle)
	if not isTruckerVehicle(vehicle) or (currentPlate and currentPlate ~= vehiclePlate) then
		return notify(localeStrings.error_vehicle_not_correct, 'error')
	end
	if not areBackDoorsOpen(vehicle) then
		openTrunkDoors(vehicle)
		Wait(500)
		if not areBackDoorsOpen(vehicle) then
			return notify(localeStrings.error_backdoors_not_open, 'error')
		end
	end
	local pedCoords = GetEntityCoords(ped)
	local trunkCoords = GetOffsetFromEntityInWorldCoords(vehicle, 0, -2.5, 0)
	local distance = #(pedCoords - trunkCoords)
	if distance > (sharedConfig.boxGrab and sharedConfig.boxGrab.maxDistance or 3.0) then
		return notify(localeStrings.error_too_far_from_trunk, 'error')
	end
	local success = true
	if lib and lib.progressCircle then
		success = lib.progressCircle({
			duration = sharedConfig.boxGrab and sharedConfig.boxGrab.grabTime or 2000,
			position = 'bottom',
			useWhileDead = false,
			canCancel = true,
			disable = { car = true, mouse = false, combat = true, move = true },
			anim = sharedConfig.animations and sharedConfig.animations.grabBox or { dict = 'anim@gangops@facility@servers@', clip = 'hotwire' }
		})
	else
		Citizen.Wait(2000)
	end
	if success then
		if exports and exports.scully_emotemenu then exports.scully_emotemenu:playEmoteByCommand(sharedConfig.animations and sharedConfig.animations.boxEmote or 'box') end
		hasBox = true
		deliveryTimeout = GetGameTimer() + (sharedConfig.boxGrab and sharedConfig.boxGrab.timeout or 300000)
		notify(localeStrings.info_deliver_to_store or "Deliver the box to the store.", 'info')
		pushUiState()
		CreateThread(function()
			while hasBox and GetGameTimer() < deliveryTimeout do Wait(1000) end
			if hasBox then
				notify('Delivery timed out. Return to the truck to get another box.', 'error')
				if exports and exports.scully_emotemenu then exports.scully_emotemenu:cancelEmote() end
				ClearPedTasks(ped)
				hasBox = false
				pushUiState()
			end
		end)
	else
		notify(localeStrings.error_cancelled or "Action cancelled.", 'error')
		ClearPedTasks(ped)
	end
end

function addBoxGrabTarget(vehicle)
	if exports and exports.ox_target then
		exports.ox_target:addLocalEntity(vehicle, {
			{
				name = 'trucker_grab_box',
				icon = 'fas fa-box',
				label = localeStrings.grab_box,
				distance = 3.0,
				onSelect = getInTrunk,
				canInteract = function()
					return jobStarted and (not hasBox) and areBackDoorsOpen(vehicle)
				end
			}
		})
	end
end

local function deliver()
	if isDelivering then return false end
	if not jobStarted then
		notify('Press Start before delivering.', 'error')
		return false
	end
	isDelivering = true
	local ped = PlayerPedId()
	if IsPedInAnyVehicle(ped, false) then
		notify(" Get out of your vehicle first to deliver", "error")
		isDelivering = false
		return false
	end
	if not hasBox then
		notify(" You don't have a box to deliver", "error")
		isDelivering = false
		return false
	end
	if not currentLocation or not currentLocation.coords then
		notify(" No delivery location set", "error")
		isDelivering = false
		return false
	end
	local playerCoords = GetEntityCoords(ped)
	local deliveryCoords = currentLocation.coords
	local distance = #(playerCoords - vector3(deliveryCoords.x, deliveryCoords.y, deliveryCoords.z))
	if distance > 5.0 then
		notify(" Too far from the delivery point", "error")
		isDelivering = false
		return false
	end
	local deliveryTime = (currentLocation and currentLocation.deliveryTime) or (sharedConfig.boxGrab and sharedConfig.boxGrab.deliveryTime) or 3000
	local success = true
	if lib and lib.progressCircle then
		success = lib.progressCircle({ duration = deliveryTime, label = 'Delivering package...', position = 'bottom', useWhileDead = false, canCancel = true, disable = { car = true, mouse = false, combat = true, move = true }, anim = { dict = 'anim@gangops@facility@servers@', clip = 'hotwire', flag = 1 } })
	else
		Citizen.Wait(deliveryTime)
	end
	if not success then
		notify(" Delivery cancelled", "error")
		ClearPedTasks(ped)
		isDelivering = false
		return false
	end
	if exports and exports.scully_emotemenu then exports.scully_emotemenu:cancelEmote() end
	ClearPedTasks(ped)
	hasBox = false
	isDelivering = false
	currentLocation.currentCount = (currentLocation.currentCount or 0) + 1
	completedDeliveries = completedDeliveries + 1
	TriggerServerEvent('qbx_truckerjob:server:recordDrop')
	notify((" Package delivered! %d/%d here"):format(currentLocation.currentCount, currentLocation.dropCount), "success")
	pushUiState()
	if currentLocation.currentCount >= currentLocation.dropCount then
		if DoesBlipExist(currentBlip) then RemoveBlip(currentBlip) ClearAllBlipRoutes() currentBlip = 0 end
		if currentLocation.zoneCombo and currentLocation.zoneCombo.remove then currentLocation.zoneCombo:remove() end
		if currentLocation.npcPed and DoesEntityExist(currentLocation.npcPed) then
			if exports and exports.ox_target then exports.ox_target:removeLocalEntity(currentLocation.npcPed, 'deliver_box_npc') end
			DeleteEntity(currentLocation.npcPed)
		end
		currentLocation = {}
		pushUiState()
		if completedDeliveries >= totalDeliveries then
			notify(" All deliveries complete! Return to depot.", "success")
			createDepotReturnBlip()
		else
			Citizen.CreateThread(function()
				Citizen.Wait(1000)
				local newLocationIndex, newDrop = lib and lib.callback and lib.callback.await('qbx_truckerjob:server:getNewTask', false, 5000)
				if newLocationIndex and newLocationIndex > 0 then
					notify(" New delivery assigned", "info")
					getNewLocation(newLocationIndex, newDrop)
					pushUiState()
				else
					notify(" No more tasks, return to depot", "success")
					createDepotReturnBlip()
				end
			end)
		end
	end
	return true
end

function getNewLocation(locationIndex, drop)
	local pool
	if sharedConfig.deliveries and sharedConfig.deliveries.stores then pool = sharedConfig.deliveries.stores end
	if not pool or not pool[locationIndex] then return false end
	local store = pool[locationIndex]
	currentLocation = { dropCount = drop or 1, currentCount = 0, storeLabel = store.label or "Delivery Location", coords = store.coords, type = 'store' }
	if currentBlip and DoesBlipExist(currentBlip) then RemoveBlip(currentBlip) ClearAllBlipRoutes() currentBlip = 0 end
	currentBlip = AddBlipForCoord(store.coords.x, store.coords.y, store.coords.z)
	SetBlipSprite(currentBlip, 52)
	SetBlipColour(currentBlip, 3)
	SetBlipRoute(currentBlip, true)
	SetBlipRouteColour(currentBlip, 3)
	SetBlipScale(currentBlip, 0.9)
	BeginTextCommandSetBlipName("STRING")
	AddTextComponentString(currentLocation.storeLabel)
	EndTextCommandSetBlipName(currentBlip)
	notify((" New delivery: %s (%d boxes)"):format(currentLocation.storeLabel, currentLocation.dropCount), "success")
	pushUiState()
	return true
end

function createDepotReturnBlip()
	if not sharedConfig.locations or not sharedConfig.locations.vehicle then
		notify(" Depot location not configured", "error")
		return
	end
	local depotCoords = sharedConfig.locations.vehicle.coords
	if DoesBlipExist(currentBlip) then RemoveBlip(currentBlip) ClearAllBlipRoutes() currentBlip = 0 end
	currentBlip = AddBlipForCoord(depotCoords.x, depotCoords.y, depotCoords.z)
	SetBlipSprite(currentBlip, 50)
	SetBlipColour(currentBlip, 5)
	SetBlipScale(currentBlip, 0.9)
	BeginTextCommandSetBlipName("STRING")
	AddTextComponentString("Return Van to Depot")
	EndTextCommandSetBlipName(currentBlip)
	SetBlipRoute(currentBlip, true)
	SetBlipRouteColour(currentBlip, 5)
	returningToDepot = true
	pushUiState()
end

local function createElement(location, spriteId)
	if not location or not location.coords then return 0 end
	local element = AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
	SetBlipSprite(element, spriteId)
	SetBlipDisplay(element, 4)
	SetBlipScale(element, 0.6)
	SetBlipAsShortRange(element, true)
	SetBlipColour(element, 5)
	BeginTextCommandSetBlipName('STRING')
	AddTextComponentSubstringPlayerName(location.label or "Unknown")
	EndTextCommandSetBlipName(element)
	return element
end

local function createElements()
	if not sharedConfig.locations then return end
	if sharedConfig.locations.vehicle then truckVehBlip = createElement(sharedConfig.locations.vehicle, 326) end
	if sharedConfig.locations.main then truckerBlip = createElement(sharedConfig.locations.main, 479) end
	createMain()
end

local function setInitState()
	removeElements()
	deleteNPC()
	currentLocation = {}
	currentBlip = 0
	hasBox = false
	jobActive = false
	jobStarted = false
	returningToStation = false
	returningToDepot = false
	currentPlate = nil
	totalDeliveries = 0
	completedDeliveries = 0
	waitingForNextDelivery = false
	isDelivering = false
	if driverNPC and DoesEntityExist(driverNPC) then DeleteEntity(driverNPC) driverNPC = nil end
	pushUiState()
end

RegisterNetEvent('qbx_truckerjob:client:spawnVehicle', function(modelHash)
	if jobActive then return notify(localeStrings.error_vehicle_already_out, 'error') end
	local success = true
	if lib and lib.progressBar then
		success = lib.progressBar({ duration = 2000, label = 'Preparing your delivery van...', useWhileDead = false, canCancel = false, disable = { car=true, move=true, combat=true } })
	end
	if not success then return end
	if not lib or not lib.callback then
		notify(" Callback system not available", "error")
		return
	end
	local netId, plate = lib.callback.await('qbx_truckerjob:server:spawnVehicle', false, modelHash)
	if not netId then 
		notify(" Failed to spawn vehicle", "error")
		return 
	end
	currentPlate = plate
	completedDeliveries = 0
	currentLocation = {}
	if DoesBlipExist(currentBlip) then SetBlipRoute(currentBlip, false) RemoveBlip(currentBlip) currentBlip = 0 end
	totalDeliveries = math.random(20, 30)
	local vehicle
	for i = 1, 20 do
		vehicle = NetToVeh(netId)
		if DoesEntityExist(vehicle) then break end
		Wait(100)
	end
	if not vehicle or not DoesEntityExist(vehicle) then return notify(" Vehicle spawn failed.", "error") end
	SetVehicleEngineOn(vehicle, true, true, false)
	jobActive = true
	jobStarted = false
	Citizen.SetTimeout(20000, function() notify((" Deliveries Today: %d"):format(totalDeliveries), "inform") end)
	Citizen.SetTimeout(3000, function()
		openTrunkDoors(vehicle)
		if type(addBoxGrabTarget) == "function" then addBoxGrabTarget(vehicle) end
	end)
	Citizen.CreateThread(function()
		Citizen.Wait(5000)
		local poolIndex, boxCount, pool = lib.callback.await('qbx_truckerjob:server:getNewTask', false, true)
		if pool then
			local pid = GetPlayerServerId(PlayerId())
			locations[pid] = locations[pid] or {}
			locations[pid].pool = pool
		end
		if poolIndex and boxCount and poolIndex > 0 then
			assignDelivery(poolIndex, boxCount)
		else
			notify(" No delivery locations available.", "error")
		end
	end)
	openNui()
	notify('Press Start in the NUI to begin deliveries.', 'inform')
	pushUiState()
end)

function assignDelivery(poolIndex, boxCount)
	local pid = GetPlayerServerId(PlayerId())
	local playerLocations = locations[pid]
	if not playerLocations or not playerLocations.pool or not playerLocations.pool[poolIndex] then return false end
	local delivery = playerLocations.pool[poolIndex]
	local deliveryPool = (delivery.type == 'house') and (sharedConfig.deliveries.houses) or (sharedConfig.deliveries.stores)
	if not deliveryPool then return false end
	local location = deliveryPool[delivery.index]
	if not location then return false end
	currentLocation = { dropCount = boxCount or 1, currentCount = 0, storeLabel = location.label or 'Delivery Location', coords = location.coords, type = delivery.type, npcPed = nil }
	if currentBlip and DoesBlipExist(currentBlip) then RemoveBlip(currentBlip) ClearAllBlipRoutes() currentBlip = 0 end
	currentBlip = AddBlipForCoord(location.coords.x, location.coords.y, location.coords.z)
	if delivery.type == 'house' then SetBlipSprite(currentBlip, 40) SetBlipColour(currentBlip, 5) else SetBlipSprite(currentBlip, 52) SetBlipColour(currentBlip, 3) end
	SetBlipRoute(currentBlip, true)
	SetBlipRouteColour(currentBlip, 3)
	SetBlipScale(currentBlip, 0.9)
	BeginTextCommandSetBlipName("STRING")
	AddTextComponentString(currentLocation.storeLabel)
	EndTextCommandSetBlipName(currentBlip)
	notify((" Next delivery: %s (%d boxes)"):format(currentLocation.storeLabel, boxCount or 1), "success")
	pushUiState()
	return true
end

AddEventHandler('onResourceStart', function(resource)
	if resource ~= GetCurrentResourceName() then return end
	setInitState()
	createElements()
end)

RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
	PlayerData = QBX and (QBX.PlayerData or {}) or {}
	PlayerJob = PlayerData.job or {}
	setInitState()
	createElements()
end)

RegisterNetEvent('QBCore:Client:OnPlayerUnload', function()
	setInitState()
end)

Citizen.CreateThread(function()
	Wait(1000)
	setInitState()
	createElements()
end)