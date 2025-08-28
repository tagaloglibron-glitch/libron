local config = require 'config.server'
local sharedConfig = require 'config.shared'

local bail = {}
local drops = {}
local locations = {}
local antiAbuse = {}
local vehicleData = {}

local function notify(player, text, notifyType, duration, subTitle, notifyPosition, notifyStyle, notifyIcon, notifyIconColor)
	if not player or not player.PlayerData then return end
	return exports.qbx_core:Notify(player.PlayerData.source, text, notifyType or 'inform', duration, subTitle, notifyPosition, notifyStyle, notifyIcon, notifyIconColor)
end

local function getPlayer(source)
	local player = exports.qbx_core:GetPlayer(source)
	if not player then 
		print(('[TruckerJob] Player not found for source: %d'):format(source))
		return nil
	end
	return player
end

local function turnAntiSpawnAbuseOn(citizenid)
	if antiAbuse[citizenid] then return end
	antiAbuse[citizenid] = true
	CreateThread(function()
		Wait(config.spawnBreakTime or 30000)
		antiAbuse[citizenid] = nil
	end)
end

local function initializePlayerSession(source)
	if locations[source] then return locations[source] end
	locations[source] = {
		pool = {},
		done = {},
		current = nil,
		totalDeliveries = 0,
		completedDeliveries = 0,
		sessionStartTime = os.time()
	}
	if not sharedConfig.deliveries then
		print('[TruckerJob] ERROR: No delivery configuration found!')
		return locations[source]
	end
	if sharedConfig.deliveries.stores then
		for i = 1, #sharedConfig.deliveries.stores do
			table.insert(locations[source].pool, { type = "store", index = i })
		end
	end
	if sharedConfig.deliveries.houses then
		for i = 1, #sharedConfig.deliveries.houses do
			table.insert(locations[source].pool, { type = "house", index = i })
		end
	end
	print(('[TruckerJob] Initialized session for source %d with %d locations'):format(source, #locations[source].pool))
	return locations[source]
end

local function cleanupPlayerSession(source)
	if locations[source] then
		print(('[TruckerJob] Cleaning up session for source: %d'):format(source))
		locations[source] = nil
	end
	if vehicleData[source] then
		vehicleData[source] = nil
	end
end

local function tableIncludes(tbl, value)
	for _, v in ipairs(tbl) do
		if v == value then return true end
	end
	return false
end

local function calculatePayment(playerDrops)
	local basePrice = math.random(config.payment and config.payment.baseMin or 100, config.payment and config.payment.baseMax or 120)
	local bonus = 0
	if playerDrops >= 20 then
		bonus = math.ceil((basePrice / 10) * 12) + 500
	elseif playerDrops >= 15 then
		bonus = math.ceil((basePrice / 10) * 10) + 400
	elseif playerDrops >= 10 then
		bonus = math.ceil((basePrice / 10) * 7) + 300
	elseif playerDrops >= 5 then
		bonus = math.ceil((basePrice / 10) * 5) + 100
	end
	local grossPay = (basePrice * playerDrops) + bonus
	local taxAmount = math.ceil((grossPay / 100) * (config.paymentTax or 10))
	local netPay = grossPay - taxAmount
	return netPay, bonus
end

RegisterNetEvent('qbx_truckerjob:server:returnVehicle', function()
	local player = getPlayer(source)
	if not player then return end
	local citizenid = player.PlayerData.citizenid
	if bail[citizenid] then
		player.Functions.AddMoney('cash', bail[citizenid], 'trucker-bail-refunded')
		notify(player, ('Bail refunded: $%d'):format(bail[citizenid]), 'success')
		bail[citizenid] = nil
	end
	if vehicleData[source] then
		vehicleData[source] = nil
	end
	print(('[TruckerJob] Vehicle returned by source: %d'):format(source))
end)

RegisterNetEvent('qbx_truckerjob:server:doBail', function(vehicleModel)
	local player = getPlayer(source)
	if not player then return end
	local citizenid = player.PlayerData.citizenid
	if antiAbuse[citizenid] then
		return notify(player, ('Vehicle rental cooldown active. Deposit required: $%d'):format(config.bailPrice), 'error')
	end
	if not vehicleModel or not sharedConfig.vehicles or not sharedConfig.vehicles[vehicleModel] then
		return notify(player, 'Invalid vehicle selection', 'error')
	end
	local money = player.PlayerData.money
	local bailPrice = config.bailPrice or 500
	if money.cash >= bailPrice then
		player.Functions.RemoveMoney('cash', bailPrice, 'trucker-bail-payment')
		notify(player, ('Deposit paid with cash: $%d'):format(bailPrice), 'success')
	elseif money.bank >= bailPrice then
		player.Functions.RemoveMoney('bank', bailPrice, 'trucker-bail-payment')
		notify(player, ('Deposit paid with bank: $%d'):format(bailPrice), 'success')
	else
		return notify(player, ('Insufficient funds. Deposit required: $%d'):format(bailPrice), 'error')
	end
	bail[citizenid] = bailPrice
	turnAntiSpawnAbuseOn(citizenid)
	drops[citizenid] = 0
	TriggerClientEvent('qbx_truckerjob:client:spawnVehicle', source, vehicleModel)
end)

RegisterNetEvent('qbx_truckerjob:server:recordDrop', function()
	local player = getPlayer(source)
	if not player then return end
	local citizenid = player.PlayerData.citizenid
	drops[citizenid] = (drops[citizenid] or 0) + 1
	notify(player, ('Delivery completed! Total so far: %d'):format(drops[citizenid]), 'success')
	print(('[TruckerJob] %s completed a drop. Total: %d'):format(citizenid, drops[citizenid]))
end)

RegisterNetEvent('qbx_truckerjob:server:getPaid', function(payAmount, completed, total)
	local player = getPlayer(source)
	if not player then return end
	local citizenid = player.PlayerData.citizenid
	local finalPayment = payAmount
	if not finalPayment then
		local playerDrops = drops[citizenid] or 0
		if playerDrops == 0 then
			return notify(player, 'No deliveries completed', 'error')
		end
		local payment = calculatePayment(playerDrops)
		finalPayment = payment
		drops[citizenid] = nil
	end
	player.Functions.AddMoney('cash', finalPayment, 'trucker-salary')
	if completed and total then
		notify(player, ('Job completed: %d/%d deliveries | Earned: $%d'):format(completed, total, finalPayment), 'success')
	else
		notify(player, ('Payment received: $%d'):format(finalPayment), 'success')
	end
	print(('[TruckerJob] Paid %s: $%d'):format(player.PlayerData.name, finalPayment))
end)

lib.callback.register('qbx_truckerjob:server:spawnVehicle', function(source, model)
	local player = getPlayer(source)
	if not player then return nil end
	if not sharedConfig.locations or not sharedConfig.locations.vehicle then
		print('[TruckerJob] ERROR: Vehicle spawn location not configured!')
		return nil
	end
	local vehicleLocation = sharedConfig.locations.vehicle
	local plate = ('TRUK%04d'):format(math.random(1, 9999))
	local spawnCoords = vector4(
		vehicleLocation.coords.x, 
		vehicleLocation.coords.y, 
		vehicleLocation.coords.z, 
		vehicleLocation.heading or vehicleLocation.rotation or 0.0
	)
	local netId = qbx.spawnVehicle({
		model = model,
		spawnSource = spawnCoords,
		warp = true,
		props = { plate = plate, modLivery = 1, color1 = 122, color2 = 122 }
	})
	if not netId or netId == 0 then
		print(('[TruckerJob] Failed to spawn vehicle model: %s for source: %d'):format(model, source))
		return nil
	end
	vehicleData[source] = { netId = netId, plate = plate, model = model, spawnTime = os.time() }
	TriggerClientEvent('vehiclekeys:client:SetOwner', source, plate)
	print(('[TruckerJob] Spawned vehicle %s (plate: %s) for source: %d'):format(model, plate, source))
	return netId, plate
end)

lib.callback.register('qbx_truckerjob:server:getNewTask', function(source, isInitial)
	local player = getPlayer(source)
	if not player then return 0, 0 end
	local playerSession = initializePlayerSession(source)
	local pool = playerSession.pool
	if #pool == 0 then
		print(('[TruckerJob] No delivery locations available for source: %d'):format(source))
		return 0, 0
	end
	if isInitial then
		local randomIndex = math.random(#pool)
		playerSession.current = randomIndex
		playerSession.totalDeliveries = math.random(config.job and config.job.minDeliveries or 3, config.job and config.job.maxDeliveries or 8)
		local delivery = pool[randomIndex]
		local dropCount = (delivery.type == "house") and 1 or math.random(config.deliveries and config.deliveries.drops and config.deliveries.drops.min or 1, config.deliveries and config.deliveries.drops and config.deliveries.drops.max or 3)
		print(('[TruckerJob] Initial task assigned to source %d: index %d, drops %d'):format(source, randomIndex, dropCount))
		return randomIndex, dropCount, pool
	end
	local currentIndex = playerSession.current
	if currentIndex then
		table.insert(playerSession.done, currentIndex)
		playerSession.completedDeliveries = playerSession.completedDeliveries + 1
	end
	local maxLocations = config.job and config.job.maxLocations or 10
	if #playerSession.done >= maxLocations or playerSession.completedDeliveries >= playerSession.totalDeliveries then
		print(('[TruckerJob] Max deliveries reached for source: %d'):format(source))
		playerSession.current = nil
		return 0, 0
	end
	local availableIndexes = {}
	for i = 1, #pool do
		if not tableIncludes(playerSession.done, i) then
			table.insert(availableIndexes, i)
		end
	end
	if #availableIndexes == 0 then
		print(('[TruckerJob] No available locations remaining for source: %d'):format(source))
		playerSession.current = nil
		return 0, 0
	end
	local nextIndex = availableIndexes[math.random(#availableIndexes)]
	playerSession.current = nextIndex
	local nextDelivery = pool[nextIndex]
	local dropCount = (nextDelivery.type == "house") and 1 or math.random(config.deliveries and config.deliveries.drops and config.deliveries.drops.min or 1, config.deliveries and config.deliveries.drops and config.deliveries.drops.max or 3)
	print(('[TruckerJob] Next task assigned to source %d: index %d, drops %d'):format(source, nextIndex, dropCount))
	return nextIndex, dropCount
end)

AddEventHandler('playerDropped', function(reason)
	local src = source
	print(('[TruckerJob] Player dropped (source: %d, reason: %s)'):format(src, reason))
	cleanupPlayerSession(src)
end)

AddEventHandler('onResourceStop', function(resourceName)
	if resourceName ~= GetCurrentResourceName() then return end
	print('[TruckerJob] Resource stopping, cleaning up data...')
	for source, _ in pairs(locations) do
		cleanupPlayerSession(source)
	end
	bail = {}
	drops = {}
	locations = {}
	antiAbuse = {}
	vehicleData = {}
end)

print('[TruckerJob] Server script loaded successfully - SIDE JOB MODE ENABLED')