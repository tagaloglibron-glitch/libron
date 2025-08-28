fx_version 'cerulean'

game 'gta5'

name 'qbx_truckerjob'
version '1.0.0'
lua54 'yes'

author 'Cursor AI'

description 'Trucker job with NUI (rent/return/paycheck + start button)'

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

ui_page 'html/index.html'

files {
	'html/index.html',
	'html/style.css',
	'html/app.js'
}

escrow_ignore {
	'config/**',
	'client/**',
	'server/**',
	'html/**'
}