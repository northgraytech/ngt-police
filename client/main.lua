local QBCore = exports['qb-core']:GetCoreObject()

-- Variables
local isOnDuty = false
local isHandcuffed = false
local isEscorted = false
local isDragged = false
local escortingPlayer = nil
local draggingPlayer = nil
local currentSpikeStrips = {}
local dutyRoster = {}

-- Events
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function()
    PlayerData = QBCore.Functions.GetPlayerData()
    isOnDuty = PlayerData.job.onduty or false
end)

RegisterNetEvent('QBCore:Client:OnJobUpdate', function(JobInfo)
    PlayerData.job = JobInfo
    isOnDuty = JobInfo.onduty or false
end)

RegisterNetEvent('ngt-policejob:client:openPoliceMenu', function()
    if not isPolice() then return end
    openPoliceMenu()
end)

RegisterNetEvent('ngt-policejob:client:getCuffed', function()
    isHandcuffed = true
    SetEnableHandcuffs(PlayerPedId(), true)
    DisablePlayerFiring(PlayerPedId(), true)
    SetCurrentPedWeapon(PlayerPedId(), `WEAPON_UNARMED`, true)
    
    -- Play handcuff animation
    local playerPed = PlayerPedId()
    RequestAnimDict("mp_arresting")
    while not HasAnimDictLoaded("mp_arresting") do
        Wait(100)
    end
    TaskPlayAnim(playerPed, "mp_arresting", "idle", 8.0, -8, -1, 49, 0, 0, 0, 0)
    
    -- Start handcuff break timer
    CreateThread(function()
        Wait(Config.HandcuffBreakTime * 1000)
        if isHandcuffed then
            QBCore.Functions.Notify('Press [G] repeatedly to try to break free', 'primary', 5000)
            startHandcuffBreakMinigame()
        end
    end)
end)

RegisterNetEvent('ngt-policejob:client:getUncuffed', function()
    isHandcuffed = false
    SetEnableHandcuffs(PlayerPedId(), false)
    DisablePlayerFiring(PlayerPedId(), false)
    ClearPedSecondaryTask(PlayerPedId())
    ClearPedTasks(PlayerPedId())
end)

RegisterNetEvent('ngt-policejob:client:getEscorted', function(officerId)
    local officerPed = GetPlayerPed(GetPlayerFromServerId(officerId))
    isEscorted = not isEscorted
    
    if isEscorted then
        AttachEntityToEntity(PlayerPedId(), officerPed, 11816, 0.54, 0.54, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
    else
        DetachEntity(PlayerPedId(), true, false)
    end
end)

RegisterNetEvent('ngt-policejob:client:getDragged', function(officerId)
    local officerPed = GetPlayerPed(GetPlayerFromServerId(officerId))
    isDragged = not isDragged
    
    if isDragged then
        AttachEntityToEntity(PlayerPedId(), officerPed, 4103, 11816, -0.088, 0.0, 0.0, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
    else
        DetachEntity(PlayerPedId(), true, false)
    end
end)

RegisterNetEvent('ngt-policejob:client:showSearchResults', function(items)
    local searchMenu = {
        {
            header = "Search Results",
            isMenuHeader = true
        }
    }
    
    if #items > 0 then
        for k, v in pairs(items) do
            searchMenu[#searchMenu + 1] = {
                header = v.label,
                txt = "Amount: " .. v.amount
            }
        end
    else
        searchMenu[#searchMenu + 1] = {
            header = "No items found",
            txt = "Player has no items"
        }
    end
    
    searchMenu[#searchMenu + 1] = {
        header = "Close",
        params = {
            event = "qb-menu:client:closeMenu"
        }
    }
    
    exports['qb-menu']:openMenu(searchMenu)
end)

RegisterNetEvent('ngt-policejob:client:createSpikeStrip', function(spikeId, coords, heading)
    local spikeStrip = CreateObject(GetHashKey(Config.SpikeStripModel), coords.x, coords.y, coords.z, true, true, true)
    SetEntityHeading(spikeStrip, heading)
    PlaceObjectOnGroundProperly(spikeStrip)
    FreezeEntityPosition(spikeStrip, true)
    
    currentSpikeStrips[spikeId] = spikeStrip
    
    -- Create spike strip damage thread
    CreateThread(function()
        while DoesEntityExist(spikeStrip) do
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)
            local spikeCoords = GetEntityCoords(spikeStrip)
            
            if #(playerCoords - spikeCoords) < 5.0 then
                local vehicle = GetVehiclePedIsIn(playerPed, false)
                if vehicle ~= 0 and GetPedInVehicleSeat(vehicle, -1) == playerPed then
                    local speed = GetEntitySpeed(vehicle)
                    if speed > 5.0 then
                        -- Damage tires
                        SetVehicleTyreBurst(vehicle, 0, true, Config.SpikeStripDamage)
                        SetVehicleTyreBurst(vehicle, 1, true, Config.SpikeStripDamage)
                        SetVehicleTyreBurst(vehicle, 4, true, Config.SpikeStripDamage)
                        SetVehicleTyreBurst(vehicle, 5, true, Config.SpikeStripDamage)
                        
                        QBCore.Functions.Notify('Your tires have been spiked!', 'error')
                        break
                    end
                end
            end
            Wait(100)
        end
    end)
end)

RegisterNetEvent('ngt-policejob:client:removeSpikeStrip', function(spikeId)
    if currentSpikeStrips[spikeId] then
        DeleteEntity(currentSpikeStrips[spikeId])
        currentSpikeStrips[spikeId] = nil
    end
end)

RegisterNetEvent('ngt-policejob:client:updateDutyRoster', function(roster)
    dutyRoster = roster
end)

RegisterNetEvent('ngt-policejob:client:setBossMenuData', function(data)
    SendNUIMessage({
        action = 'setBossMenuData',
        data = data
    })
end)

RegisterNetEvent('ngt-policejob:client:setCertifications', function(data)
    SendNUIMessage({
        action = 'setCertifications',
        data = data
    })
end)

RegisterNetEvent('ngt-policejob:client:setSubdivisions', function(data)
    SendNUIMessage({
        action = 'setSubdivisions',
        data = data
    })
end)

RegisterNetEvent('ngt-policejob:client:setArrestLog', function(data)
    SendNUIMessage({
        action = 'setArrestLog',
        data = data
    })
end)

-- Functions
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

function isBoss()
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not isPolice() then return false end
    
    for _, grade in pairs(Config.BossGrades) do
        if PlayerData.job.grade.level == grade then
            return true
        end
    end
    return false
end

function openPoliceMenu()
    if not isPolice() then return end
    
    SetNuiFocus(true, true)
    SendNUIMessage({
        action = 'openMenu',
        playerData = {
            name = QBCore.Functions.GetPlayerData().charinfo.firstname .. ' ' .. QBCore.Functions.GetPlayerData().charinfo.lastname,
            grade = QBCore.Functions.GetPlayerData().job.grade.name,
            isBoss = isBoss(),
            isOnDuty = isOnDuty
        },
        dutyRoster = dutyRoster
    })
end

function getNearestPlayer()
    local players = GetActivePlayers()
    local closestDistance = -1
    local closestPlayer = -1
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)

    for _, playerId in ipairs(players) do
        local targetPed = GetPlayerPed(playerId)
        if targetPed ~= playerPed then
            local targetCoords = GetEntityCoords(targetPed)
            local distance = #(playerCoords - targetCoords)
            if closestDistance == -1 or closestDistance > distance then
                closestPlayer = playerId
                closestDistance = distance
            end
        end
    end

    if closestDistance ~= -1 and closestDistance <= 3.0 then
        return GetPlayerServerId(closestPlayer)
    else
        return nil
    end
end

function startHandcuffBreakMinigame()
    local breakAttempts = 0
    local maxAttempts = 10
    local successfulAttempts = 0
    local requiredSuccess = math.random(7, 9)
    
    CreateThread(function()
        while isHandcuffed and breakAttempts < maxAttempts do
            if IsControlJustPressed(0, 47) then -- G key
                breakAttempts = breakAttempts + 1
                
                if math.random(1, 100) <= 30 then -- 30% success rate per attempt
                    successfulAttempts = successfulAttempts + 1
                    QBCore.Functions.Notify('Progress: ' .. successfulAttempts .. '/' .. requiredSuccess, 'primary')
                    
                    if successfulAttempts >= requiredSuccess then
                        if math.random(1, 100) <= Config.HandcuffBreakChance then
                            TriggerServerEvent('ngt-policejob:server:breakHandcuffs')
                            QBCore.Functions.Notify('You broke free from the handcuffs!', 'success')
                            break
                        else
                            QBCore.Functions.Notify('The handcuffs are too strong!', 'error')
                            break
                        end
                    end
                else
                    QBCore.Functions.Notify('Failed attempt: ' .. breakAttempts .. '/' .. maxAttempts, 'error')
                end
            end
            Wait(0)
        end
        
        if breakAttempts >= maxAttempts and isHandcuffed then
            QBCore.Functions.Notify('You gave up trying to break free', 'error')
        end
    end)
end

-- NUI Callbacks
RegisterNUICallback('closeMenu', function(data, cb)
    SetNuiFocus(false, false)
    cb('ok')
end)

RegisterNUICallback('toggleDuty', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:toggleDuty')
    cb('ok')
end)

RegisterNUICallback('cuffNearestPlayer', function(data, cb)
    local targetId = getNearestPlayer()
    if targetId then
        TriggerServerEvent('ngt-policejob:server:handcuffPlayer', targetId)
    else
        QBCore.Functions.Notify('No players nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('escortPlayer', function(data, cb)
    local targetId = getNearestPlayer()
    if targetId then
        TriggerServerEvent('ngt-policejob:server:escortPlayer', targetId)
    else
        QBCore.Functions.Notify('No players nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('searchPlayer', function(data, cb)
    local targetId = getNearestPlayer()
    if targetId then
        TriggerServerEvent('ngt-policejob:server:searchPlayer', targetId)
    else
        QBCore.Functions.Notify('No players nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('dragPlayer', function(data, cb)
    local targetId = getNearestPlayer()
    if targetId then
        TriggerServerEvent('ngt-policejob:server:dragPlayer', targetId)
    else
        QBCore.Functions.Notify('No players nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('placeSpikeStrip', function(data, cb)
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    local heading = GetEntityHeading(playerPed)
    
    TriggerServerEvent('ngt-policejob:server:createSpikeStrip', coords, heading)
    QBCore.Functions.Notify('Spike strip placed', 'success')
    cb('ok')
end)

RegisterNUICallback('impoundVehicle', function(data, cb)
    local playerPed = PlayerPedId()
    local vehicle = QBCore.Functions.GetClosestVehicle()
    
    if vehicle ~= 0 then
        local plate = QBCore.Functions.GetPlate(vehicle)
        TriggerServerEvent('ngt-policejob:server:impoundVehicle', plate, Config.ImpoundPrice)
        DeleteVehicle(vehicle)
    else
        QBCore.Functions.Notify('No vehicle nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('getBossMenuData', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:getBossMenuData')
    cb('ok')
end)

RegisterNUICallback('hireEmployee', function(data, cb)
    local targetId = getNearestPlayer()
    if targetId then
        TriggerServerEvent('ngt-policejob:server:hireEmployee', targetId)
    else
        QBCore.Functions.Notify('No players nearby', 'error')
    end
    cb('ok')
end)

RegisterNUICallback('fireEmployee', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:fireEmployee', data.citizenid)
    cb('ok')
end)

RegisterNUICallback('promoteEmployee', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:promoteEmployee', data.citizenid)
    cb('ok')
end)

RegisterNUICallback('demoteEmployee', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:demoteEmployee', data.citizenid)
    cb('ok')
end)

RegisterNUICallback('addCertification', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:addCertification', data.citizenid, data.certification)
    cb('ok')
end)

RegisterNUICallback('getCertifications', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:getCertifications')
    cb('ok')
end)

RegisterNUICallback('getSubdivisions', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:getSubdivisions')
    cb('ok')
end)

RegisterNUICallback('getDutyRoster', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:getDutyRoster')
    cb('ok')
end)

RegisterNUICallback('getArrestLog', function(data, cb)
    TriggerServerEvent('ngt-policejob:server:getArrestLog')
    cb('ok')
end)

-- Key Mapping
RegisterKeyMapping('policemenu', 'Open Police Menu', 'keyboard', 'F6')

-- Commands
RegisterCommand('policemenu', function()
    if isPolice() and isOnDuty then
        openPoliceMenu()
    end
end)

-- Disable controls when handcuffed
CreateThread(function()
    while true do
        if isHandcuffed then
            DisableControlAction(0, 1, true) -- LookLeftRight
            DisableControlAction(0, 2, true) -- LookUpDown
            DisableControlAction(0, 24, true) -- Attack
            DisableControlAction(0, 257, true) -- Attack2
            DisableControlAction(0, 25, true) -- Aim
            DisableControlAction(0, 263, true) -- MeleeAttack1
            DisableControlAction(0, 32, true) -- MoveUpOnly
            DisableControlAction(0, 34, true) -- MoveLeftOnly
            DisableControlAction(0, 31, true) -- MoveUpDown
            DisableControlAction(0, 30, true) -- MoveLeftRight
            DisableControlAction(0, 36, true) -- INPUT_DUCK
            DisableControlAction(0, 21, true) -- Sprint
            DisableControlAction(0, 22, true) -- Jump
            DisableControlAction(0, 44, true) -- Cover
            DisableControlAction(0, 37, true) -- SelectWeapon
            DisableControlAction(0, 23, true) -- Also 'enter'
            DisableControlAction(0, 288, true) -- Disable phone
            DisableControlAction(0, 289, true) -- Inventory
            DisableControlAction(0, 170, true) -- Animations
            DisableControlAction(0, 167, true) -- Job
            DisableControlAction(0, 0, true) -- Disable changing view
            DisableControlAction(0, 26, true) -- Disable looking behind
            DisableControlAction(0, 73, true) -- Disable clearing animation
            DisableControlAction(2, 199, true) -- Disable pause screen
            DisableControlAction(0, 59, true) -- Disable steering in vehicle
            DisableControlAction(0, 71, true) -- Disable driving forward in vehicle
            DisableControlAction(0, 72, true) -- Disable reversing in vehicle
            DisableControlAction(0, 47, true) -- Disable weapon
            DisableControlAction(0, 264, true) -- Disable melee
            DisableControlAction(0, 257, true) -- Disable melee
            DisableControlAction(0, 140, true) -- Disable melee
            DisableControlAction(0, 141, true) -- Disable melee
            DisableControlAction(0, 142, true) -- Disable melee
            DisableControlAction(0, 143, true) -- Disable melee
            DisableControlAction(0, 75, true) -- Disable exit vehicle
            DisableControlAction(27, 75, true) -- Disable exit vehicle
        end
        Wait(0)
    end
end)
