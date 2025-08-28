return {
	job = {
		maxLocations   = 10,
		spawnBreakTime = 300000,
		bailPrice      = 250,
		paymentTax     = 15
	},

	deliveries = {
		drops       = { min = 3, max = 3 },
		allowPartial= true,
		bonusFull   = 100
	},

	vehicleTypes = {
		truck = { model = "mule", capacity = 5, payMultiplier = 1.0 },
		van   = { model = "pony", capacity = 3, payMultiplier = 0.8 }
	}
}