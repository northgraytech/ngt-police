local QBCore = exports['qb-core']:GetCoreObject()

-- QB-Target Integration
CreateThread(function()
    if Config.UseTarget then
        -- Player interactions
        exports['qb-target']:AddGlobalPlayer({
            options = {
                {
                    type = "client",
                    event = "ngt-policejob:client:cuffPlayer",
                    icon = "fas fa-handcuffs",
                    label = "Handcuff",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                },
                {
                    type = "client", 
                    event = "ngt-policejob:client:escortPlayer",
                    icon = "fas fa-hand-holding",
                    label = "Escort",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                },
                {
                    type = "client",
                    event = "ngt-policejob:client:searchPlayer", 
                    icon = "fas fa-search",
                    label = "Search",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                },
                {
                    type = "client",
                    event = "ngt-policejob:client:friskPlayer",
                    icon = "fas fa-hand-paper",
                    label = "Frisk",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                }
            },
            distance = 2.5
        })

        -- Vehicle interactions
        exports['qb-target']:AddGlobalVehicle({
            options = {
                {
                    type = "client",
                    event = "ngt-policejob:client:impoundVehicle",
                    icon = "fas fa-car",
                    label = "Impound Vehicle",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                },
                {
                    type = "client",
                    event = "ngt-policejob:client:searchVehicle",
                    icon = "fas fa-search",
                    label = "Search Vehicle",
                    canInteract = function(entity)
                        return isPolice() and isOnDuty
                    end
                }
            },
            distance = 2.5
        })
    end
end)

-- Client Events for QB-Target
RegisterNetEvent('ngt-policejob:client:cuffPlayer', function(data)
    local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
    TriggerServerEvent('ngt-policejob:server:handcuffPlayer', targetId)
end)

RegisterNetEvent('ngt-policejob:client:escortPlayer', function(data)
    local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
    TriggerServerEvent('ngt-policejob:server:escortPlayer', targetId)
end)

RegisterNetEvent('ngt-policejob:client:searchPlayer', function(data)
    local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
    TriggerServerEvent('ngt-policejob:server:searchPlayer', targetId)
end)

RegisterNetEvent('ngt-policejob:client:friskPlayer', function(data)
    local targetId = GetPlayerServerId(NetworkGetPlayerIndexFromPed(data.entity))
    local playerPed = PlayerPedId()
    local targetPed = data.entity
    
    -- Play frisk animation
    RequestAnimDict("custom@police")
    while not HasAnimDictLoaded("custom@police") do
        RequestAnimDict("mp_common")
        Wait(100)
    end
    
    TaskPlayAnim(playerPed, "mp_common", "givetake1_a", 8.0, -8.0, -1, 0, 0, false, false, false)
    
    CreateThread(function()
        Wait(3000)
        ClearPedTasks(playerPed)
        
        -- Random chance to find contraband
        if math.random(1, 100) <= 25 then
            QBCore.Functions.Notify('You found something suspicious', 'primary')
            TriggerServerEvent('ngt-policejob:server:searchPlayer', targetId)
        else
            QBCore.Functions.Notify('Nothing suspicious found', 'success')
        end
    end)
end)

RegisterNetEvent('ngt-policejob:client:impoundVehicle', function(data)
    local vehicle = data.entity
    local plate = QBCore.Functions.GetPlate(vehicle)
    TriggerServerEvent('ngt-policejob:server:impoundVehicle', plate, Config.ImpoundPrice)
    DeleteVehicle(vehicle)
end)

RegisterNetEvent('ngt-policejob:client:searchVehicle', function(data)
    local vehicle = data.entity
    local playerPed = PlayerPedId()
    
    -- Play search animation
    RequestAnimDict("mp_common")
    while not HasAnimDictLoaded("mp_common") do
        Wait(100)
    end
    
    TaskPlayAnim(playerPed, "mp_common", "givetake1_a", 8.0, -8.0, 5000, 0, 0, false, false, false)
    
    QBCore.Functions.Progressbar("search_vehicle", "Searching vehicle...", 5000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function() -- Done
        ClearPedTasks(playerPed)
        
        -- Random chance to find items
        if math.random(1, 100) <= 30 then
            local foundItems = {
                {name = "weapon_pistol", label = "Pistol"},
                {name = "weed_baggy", label = "Bag of Weed"},
                {name = "cokebaggy", label = "Bag of Cocaine"},
                {name = "money", label = "$" .. math.random(100, 1000)}
            }
            
            local randomItem = foundItems[math.random(1, #foundItems)]
            QBCore.Functions.Notify('Found: ' .. randomItem.label, 'success')
        else
            QBCore.Functions.Notify('Nothing found in vehicle', 'primary')
        end
    end, function() -- Cancel
        ClearPedTasks(playerPed)
        QBCore.Functions.Notify('Search cancelled', 'error')
    end)
end)

-- Utility function for interactions
function isPolice()
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData.job then return false end
    
    for _, job in pairs(Config.PoliceJobs) do
        if PlayerData.job.name == job then
            return true
        end
    end
    return false
end
