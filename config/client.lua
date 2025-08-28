-- ============================================================================
-- FILE: config/client.lua - CLIENT CONFIGURATION
-- ============================================================================

return {
    -- Debug mode
    debug = true,

    -- Use ox_target instead of zones
    useTarget = true,

    -- Notification settings
    notifications = {
        position = "top-right",
        duration = 5000
    },

    -- UI settings
    ui = {
        enableAnimations = true,
        theme = "dark",
        showHelpText = true
    },

    -- Key mappings
    keys = {
        openMenu = 38, -- E key
        grabBox = 38,  -- E key
        deliver = 38   -- E key
    },

    -- Blip settings
    blips = {
        showRoute = true,
        routeColor = 2,
        deliveryColor = 3,
        depotColor = 5
    },

    -- Performance settings
    performance = {
        npcRenderDistance = 50.0,
        blipUpdateInterval = 1000,
        statusUpdateInterval = 2000
    }
}