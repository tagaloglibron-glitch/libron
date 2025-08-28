-- ============================================================================
-- FILE: config/shared.lua - SHARED CONFIGURATION
-- ============================================================================

return {
    -- Debug mode
    debug = true,

    -- Vehicle configurations
    vehicles = {
        [`mule`] = "Mule Truck",
        [`mule2`] = "Mule Truck (Variant)",
        [`mule3`] = "Mule Truck (Armored)",
        [`phantom`] = "Phantom Truck",
        [`hauler`] = "Hauler Truck",
        [`packer`] = "Packer Truck"
    },

    -- Truck door configurations for different models
    truckDoors = {
        [`mule`] = {2, 3},      -- Rear doors
        [`mule2`] = {2, 3},     -- Rear doors
        [`mule3`] = {2, 3},     -- Rear doors
        [`phantom`] = {5},      -- Trailer door
        [`hauler`] = {5},       -- Trailer door
        [`packer`] = {2, 3}     -- Rear doors
    },

    -- Location configurations
    locations = {
        -- Main NPC location
        main = {
            coords = vector3(129.6644, -3220.2898, 5.8576),
            size = vector3(3, 3, 3),
            rotation = 0,
            label = "Pickup Paycheck",
            icon = "fas fa-money-bill",
            markerRadius = 2.0,
            interactionsRadius = 1.5,
            markerType = 1,
            debug = false
        },

        -- Vehicle spawn/return location
        vehicle = {
            coords = vector4(129.0339, -3178.6028, 5.8960, 270.0),
            label = "Vehicle Depot"
        },

        -- Main NPC
        npc = {
            model = "s_m_m_trucker_01",
            coords = vector3(129.6644, -3220.2898, 5.8576),
            heading = 1.1093
        },

        -- Rental NPC
        rentalNpc = {
            model = "s_m_m_autoshop_02",
            coords = vector3(130.0339, -3178.6028, 5.8960),
            heading = 176.9028
        }
    },

    -- Box grabbing configurations
    boxGrab = {
        grabTime = 2000,        -- Time to grab box (ms)
        deliveryTime = 3000,    -- Time to deliver box (ms)
        maxDistance = 3.0,      -- Max distance from truck
        timeout = 300000        -- Box timeout (5 minutes)
    },

    -- Animation configurations
    animations = {
        grabBox = {
            dict = "anim@gangops@facility@servers@",
            clip = "hotwire"
        },
        boxEmote = "box"
    },

    -- Delivery locations
    deliveries = {
        -- Store delivery locations (3 boxes each)
        stores = {
            {
                label = "24/7 Supermarket",
                coords = vector3(25.7, -1347.3, 29.49),
                rotation = 0.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Rob's Liquor Store",
                coords = vector3(-707.5, -914.2, 19.21),
                rotation = 90.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Limited LTD Gasoline",
                coords = vector3(-48.5, -1757.5, 29.42),
                rotation = 45.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Xero Gas Station",
                coords = vector3(1135.8, -982.2, 46.41),
                rotation = 270.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "LTD Gasoline Grapeseed",
                coords = vector3(1697.9, 4924.4, 42.06),
                rotation = 135.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Sandy Shores 24/7",
                coords = vector3(1961.1, 3740.0, 32.34),
                rotation = 210.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Paleto Bay 24/7",
                coords = vector3(163.4, 6641.9, 31.70),
                rotation = 315.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Great Ocean Highway LTD",
                coords = vector3(-2967.8, 390.9, 15.04),
                rotation = 90.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Banham Canyon 24/7",
                coords = vector3(-3038.9, 585.9, 7.90),
                rotation = 15.0,
                npcModel = "mp_m_shopkeep_01"
            },
            {
                label = "Inseno Road 24/7",
                coords = vector3(-3241.9, 1001.4, 12.83),
                rotation = 0.0,
                npcModel = "mp_m_shopkeep_01"
            }
        },

        -- House delivery locations (1 box each)
        houses = {
            {
                label = "Grove Street House",
                coords = vector3(-14.5, -1441.7, 31.10),
                rotation = 0.0,
                npcModel = "a_m_m_bevhills_01"
            },
            {
                label = "Vinewood Hills Mansion",
                coords = vector3(1260.6, -430.3, 70.0),
                rotation = 180.0,
                npcModel = "a_m_m_bevhills_02"
            },
            {
                label = "Mirror Park House",
                coords = vector3(1051.2, -497.8, 64.08),
                rotation = 90.0,
                npcModel = "a_f_m_bevhills_01"
            },
            {
                label = "East Los Santos House",
                coords = vector3(1273.9, -1720.1, 54.77),
                rotation = 270.0,
                npcModel = "a_m_m_eastsa_01"
            },
            {
                label = "Sandy Shores Trailer",
                coords = vector3(1973.9, 3815.2, 33.42),
                rotation = 135.0,
                npcModel = "a_m_m_hillbilly_01"
            },
            {
                label = "Paleto Bay House",
                coords = vector3(-378.1, 6207.9, 31.84),
                rotation = 225.0,
                npcModel = "a_m_m_farmer_01"
            },
            {
                label = "Grapeseed Farm House",
                coords = vector3(1662.5, 4776.2, 42.01),
                rotation = 90.0,
                npcModel = "a_m_m_farmer_01"
            },
            {
                label = "Great Chaparral House",
                coords = vector3(-1193.4, 2606.4, 3.24),
                rotation = 315.0,
                npcModel = "a_m_m_hillbilly_02"
            },
            {
                label = "Chumash Beach House",
                coords = vector3(-3086.4, 339.2, 6.37),
                rotation = 180.0,
                npcModel = "a_m_m_beach_01"
            },
            {
                label = "Del Perro Apartment",
                coords = vector3(-1898.6, -572.6, 11.87),
                rotation = 45.0,
                npcModel = "a_m_m_bevhills_01"
            },
            {
                label = "Rockford Hills House",
                coords = vector3(-765.5, 615.9, 144.2),
                rotation = 270.0,
                npcModel = "a_m_m_bevhills_02"
            },
            {
                label = "Strawberry House",
                coords = vector3(315.4, -229.5, 54.22),
                rotation = 0.0,
                npcModel = "a_f_m_downtown_01"
            },
            {
                label = "Davis House",
                coords = vector3(5.2, -1884.1, 23.69),
                rotation = 180.0,
                npcModel = "a_m_m_soucent_01"
            },
            {
                label = "Chamberlain Hills House",
                coords = vector3(-1289.4, -1267.3, 4.52),
                rotation = 90.0,
                npcModel = "a_m_m_soucent_02"
            },
            {
                label = "Forum Drive House",
                coords = vector3(-1315.7, -835.4, 17.15),
                rotation = 135.0,
                npcModel = "a_f_m_soucent_01"
            }
        }
    }
}