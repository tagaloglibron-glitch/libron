fx_version 'cerulean'
game 'gta5'

name 'qbx_truckerjob'
description 'Enhanced Trucker Job with Modern NUI for QBX Framework'
author 'Enhanced by AI Assistant'
version '2.0.0'

-- Dependencies
dependencies {
    'qbx_core',
    'ox_lib'
}

-- Lua 5.4
lua54 'yes'

-- Client Scripts
client_scripts {
    'client/utils.lua',
    'client/delivery.lua',
    'client/npc.lua',
    'client/nui.lua',
    'client/vehicle.lua',
    'client/main.lua'
}

-- Server Scripts
server_scripts {
    'server/main.lua'
}

-- Shared Scripts
shared_scripts {
    '@ox_lib/init.lua',
    'config/shared.lua'
}

-- NUI Files
ui_page 'html/index.html'

files {
    'html/index.html',
    'html/script.js',
    'html/style.css',
    'config/client.lua',
    'config/server.lua'
}

-- Provide exports
provide 'qbx_truckerjob'