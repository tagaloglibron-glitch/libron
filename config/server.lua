-- ============================================================================
-- FILE: config/server.lua - SERVER CONFIGURATION
-- ============================================================================

return {
    -- Debug mode
    debug = true,

    -- Job settings
    job = {
        bailPrice = 500,        -- Deposit required to rent vehicle
        spawnBreakTime = 30000, -- Cooldown between vehicle spawns (ms)
        minDeliveries = 15,     -- Minimum deliveries per session
        maxDeliveries = 25,     -- Maximum deliveries per session
        maxLocations = 20,      -- Maximum locations before job ends
        paymentTax = 10         -- Tax percentage on earnings
    },

    -- Payment settings
    payment = {
        baseMin = 150,          -- Minimum base payment per delivery
        baseMax = 200,          -- Maximum base payment per delivery
        bonusThresholds = {     -- Bonus thresholds
            { deliveries = 5, bonus = 100 },
            { deliveries = 10, bonus = 300 },
            { deliveries = 15, bonus = 400 },
            { deliveries = 20, bonus = 500 }
        }
    },

    -- Delivery settings
    deliveries = {
        drops = {
            min = 1,            -- Minimum boxes per location
            max = 3             -- Maximum boxes per location
        },
        timeout = 300000,       -- Box timeout (5 minutes)
        maxDistance = 5.0       -- Maximum distance to delivery point
    },

    -- Anti-cheat settings
    antiCheat = {
        enableDistanceCheck = true,
        enableVehicleCheck = true,
        enableJobCheck = false,  -- Disabled for side job
        maxDeliveryDistance = 10.0
    },

    -- Database settings (if using database)
    database = {
        enabled = false,
        logDeliveries = true,
        logPayments = true
    }
}