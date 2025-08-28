local config = require 'config.server'
local sharedConfig = require 'config.shared'

-- These events already exist in user's provided server logic; keep thin glue here if needed

RegisterNUICallback = RegisterNUICallback or function() end -- placeholder to avoid runtime issues if missing

-- playerDropped handler already exists in user's server snippet; re-add to ensure cleanup
AddEventHandler('playerDropped', function(reason)
	-- server cleans up sessions in main server script; kept here as fallback noop
end)