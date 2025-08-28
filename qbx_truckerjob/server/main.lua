local debugMode = GetConvarInt('qbx_truckerjob:debug', 0) == 1

local function debugPrint(...)
    if debugMode then
        print('[qbx_truckerjob][server]', ...)
    end
end

AddEventHandler('onResourceStart', function(res)
    if res ~= GetCurrentResourceName() then return end
    debugPrint('Resource started. qbx_core state =', GetResourceState('qbx_core'))
end)

-- Example server callback stub (replace with ox_lib/qbx callbacks as needed)
lib.callback.register('qbx_truckerjob:getStats', function(source)
    return {
        boxesDelivered = 0,
        totalEarnings = 0,
        timeWorkedSec = 0,
        tripsCompleted = 0,
    }
end)

