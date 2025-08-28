fx_version 'cerulean'
game 'gta5'

name 'qbx_truckerjob'
author 'Enhanced Modern Edition'
description 'Enhanced QBX Trucker Job with modern NUI and safe initialization'
version '2.0.0'

lua54 'yes'

ui_page 'html/index.html'

files {
    'html/index.html',
    'html/style.css',
    'html/app.js'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config/shared.lua'
}

server_scripts {
    '@qbx_core/modules/lib.lua',
    'config/server.lua',
    'server/main.lua'
}

client_scripts {
    '@qbx_core/modules/lib.lua',
    'config/client.lua',
    'client/main.lua'
}

dependencies {
    'qbx_core',
    'ox_lib',
    'ox_target'
}

