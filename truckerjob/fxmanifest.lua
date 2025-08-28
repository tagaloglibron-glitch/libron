fx_version 'cerulean'
lua54 'yes'
game 'gta5'

name 'qbx_truckerjob_nui'
description 'Trucker job with NUI for rent/return/paycheck and delivery control'
author 'assistant'
version '1.0.0'

ui_page 'web/index.html'

files {
    'web/index.html',
    'web/style.css',
    'web/app.js'
}

shared_scripts {
    '@ox_lib/init.lua',
    'config/shared.lua'
}

client_scripts {
    'config/client.lua',
    'client/main.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'config/server.lua',
    'server/main.lua'
}

dependencies {
    'ox_lib',
    'qbx_core'
}