local QBCore = exports['qb-core']:GetCoreObject()

-- Player duty status tracking
local DutyPlayers = {}
local HandcuffedPlayers = {}
local SpikeStrips = {}

-- Events
RegisterNetEvent('ngt-policejob:server:toggleDuty', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if not Player then return end

    local citizenid = Player.PlayerData.citizenid
    local isOnDuty = Player.PlayerData.job.onduty

    if isOnDuty then
        -- Going off duty
        Player.Functions.SetJobDuty(false)
        DutyPlayers[citizenid] = nil
        
        -- Update total duty time
        MySQL.query('SELECT session_start FROM police_duty_time WHERE citizenid = ?', {citizenid}, function(result)
            if result[1] and result[1].session_start then
                local sessionTime = os.time() - result[1].session_start
                MySQL.update('UPDATE police_duty_time SET total_time = total_time + ?, session_start = NULL WHERE citizenid = ?', {
                    sessionTime, citizenid
                })
            end
        end)
        
        TriggerClientEvent('QBCore:Notify', src, 'You are now off duty', 'success')
    else
        -- Going on duty
        Player.Functions.SetJobDuty(true)
        DutyPlayers[citizenid] = {
            name = Player.PlayerData.charinfo.firstname .. ' ' .. Player.PlayerData.charinfo.lastname,
            grade = Player.PlayerData.job.grade.name,
            sessionStart = os.time()
        }
        
        -- Record duty start time
        MySQL.insert('INSERT INTO police_duty_time (citizenid, session_start) VALUES (?, ?) ON DUPLICATE KEY UPDATE session_start = ?', {
            citizenid, os.time(), os.time()
        })
        
        TriggerClientEvent('QBCore:Notify', src, 'You are now on duty', 'success')
    end

    -- Update all clients with new duty roster
    TriggerClientEvent('ngt-policejob:client:updateDutyRoster', -1, DutyPlayers)
end)

RegisterNetEvent('ngt-policejob:server:handcuffPlayer', function(targetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local Target = QBCore.Functions.GetPlayer(targetId)
    
    if not Player or not Target then return end
    if not isPolice(Player) then return end

    local targetCitizenId = Target.PlayerData.citizenid
    
    if HandcuffedPlayers[targetCitizenId] then
        -- Uncuff player
        HandcuffedPlayers[targetCitizenId] = nil
        TriggerClientEvent('ngt-policejob:client:getUncuffed', targetId)
        TriggerClientEvent('QBCore:Notify', src, 'Player uncuffed', 'success')
        TriggerClientEvent('QBCore:Notify', targetId, 'You have been uncuffed', 'success')
    else
        -- Cuff player
        HandcuffedPlayers[targetCitizenId] = true
        TriggerClientEvent('ngt-policejob:client:getCuffed', targetId)
        TriggerClientEvent('QBCore:Notify', src, 'Player handcuffed', 'success')
        TriggerClientEvent('QBCore:Notify', targetId, 'You have been handcuffed', 'error')
    end
end)

RegisterNetEvent('ngt-policejob:server:escortPlayer', function(targetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    TriggerClientEvent('ngt-policejob:client:getEscorted', targetId, src)
end)

RegisterNetEvent('ngt-policejob:server:searchPlayer', function(targetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local Target = QBCore.Functions.GetPlayer(targetId)
    
    if not Player or not Target or not isPolice(Player) then return end
    
    local targetItems = Target.PlayerData.items
    local searchResults = {}
    
    for k, v in pairs(targetItems) do
        if v.amount > 0 then
            table.insert(searchResults, {
                name = v.name,
                amount = v.amount,
                label = QBCore.Shared.Items[v.name] and QBCore.Shared.Items[v.name].label or v.name
            })
        end
    end
    
    TriggerClientEvent('ngt-policejob:client:showSearchResults', src, searchResults)
end)

RegisterNetEvent('ngt-policejob:server:dragPlayer', function(targetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    TriggerClientEvent('ngt-policejob:client:getDragged', targetId, src)
end)

RegisterNetEvent('ngt-policejob:server:impoundVehicle', function(plate, price)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    MySQL.update('UPDATE player_vehicles SET state = ? WHERE plate = ?', {2, plate})
    TriggerClientEvent('QBCore:Notify', src, 'Vehicle impounded successfully', 'success')
end)

RegisterNetEvent('ngt-policejob:server:createSpikeStrip', function(coords, heading)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    local spikeId = #SpikeStrips + 1
    SpikeStrips[spikeId] = {
        coords = coords,
        heading = heading,
        creator = src
    }
    
    TriggerClientEvent('ngt-policejob:client:createSpikeStrip', -1, spikeId, coords, heading)
end)

RegisterNetEvent('ngt-policejob:server:removeSpikeStrip', function(spikeId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    if SpikeStrips[spikeId] then
        SpikeStrips[spikeId] = nil
        TriggerClientEvent('ngt-policejob:client:removeSpikeStrip', -1, spikeId)
    end
end)

-- NUI Callbacks
RegisterNetEvent('ngt-policejob:server:getBossMenuData', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isBoss(Player) then return end
    
    local employees = {}
    local players = QBCore.Functions.GetQBPlayers()
    
    for k, v in pairs(players) do
        if isPolice(v) then
            table.insert(employees, {
                citizenid = v.PlayerData.citizenid,
                name = v.PlayerData.charinfo.firstname .. ' ' .. v.PlayerData.charinfo.lastname,
                grade = v.PlayerData.job.grade.level,
                gradeName = v.PlayerData.job.grade.name
            })
        end
    end
    
    TriggerClientEvent('ngt-policejob:client:setBossMenuData', src, employees)
end)

RegisterNetEvent('ngt-policejob:server:hireEmployee', function(targetId)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local Target = QBCore.Functions.GetPlayer(targetId)
    
    if not Player or not Target or not isBoss(Player) then return end
    
    Target.Functions.SetJob('police', 0)
    TriggerClientEvent('QBCore:Notify', src, 'Employee hired successfully', 'success')
    TriggerClientEvent('QBCore:Notify', targetId, 'You have been hired as a police officer', 'success')
end)

RegisterNetEvent('ngt-policejob:server:fireEmployee', function(citizenid)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isBoss(Player) then return end
    
    local Target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if Target then
        Target.Functions.SetJob('unemployed', 0)
        TriggerClientEvent('QBCore:Notify', Target.PlayerData.source, 'You have been fired from the police department', 'error')
    end
    
    TriggerClientEvent('QBCore:Notify', src, 'Employee fired successfully', 'success')
end)

RegisterNetEvent('ngt-policejob:server:promoteEmployee', function(citizenid)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isBoss(Player) then return end
    
    local Target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if Target then
        local currentGrade = Target.PlayerData.job.grade.level
        if currentGrade < 10 then
            Target.Functions.SetJob('police', currentGrade + 1)
            TriggerClientEvent('QBCore:Notify', Target.PlayerData.source, 'You have been promoted!', 'success')
        end
    end
    
    TriggerClientEvent('QBCore:Notify', src, 'Employee promoted successfully', 'success')
end)

RegisterNetEvent('ngt-policejob:server:demoteEmployee', function(citizenid)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isBoss(Player) then return end
    
    local Target = QBCore.Functions.GetPlayerByCitizenId(citizenid)
    if Target then
        local currentGrade = Target.PlayerData.job.grade.level
        if currentGrade > 0 then
            Target.Functions.SetJob('police', currentGrade - 1)
            TriggerClientEvent('QBCore:Notify', Target.PlayerData.source, 'You have been demoted', 'error')
        end
    end
    
    TriggerClientEvent('QBCore:Notify', src, 'Employee demoted successfully', 'success')
end)

RegisterNetEvent('ngt-policejob:server:addCertification', function(citizenid, certification)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isSupervisor(Player) then return end
    
    MySQL.insert('INSERT INTO police_certifications (citizenid, certification, issued_by) VALUES (?, ?, ?)', {
        citizenid, certification, Player.PlayerData.citizenid
    })
    
    TriggerClientEvent('QBCore:Notify', src, 'Certification added successfully', 'success')
end)

RegisterNetEvent('ngt-policejob:server:getCertifications', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    MySQL.query('SELECT * FROM police_certifications WHERE citizenid = ?', {Player.PlayerData.citizenid}, function(result)
        TriggerClientEvent('ngt-policejob:client:setCertifications', src, result)
    end)
end)

RegisterNetEvent('ngt-policejob:server:getSubdivisions', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    MySQL.query('SELECT * FROM police_subdivisions WHERE citizenid = ?', {Player.PlayerData.citizenid}, function(result)
        TriggerClientEvent('ngt-policejob:client:setSubdivisions', src, result)
    end)
end)

RegisterNetEvent('ngt-policejob:server:getDutyRoster', function()
    local src = source
    TriggerClientEvent('ngt-policejob:client:updateDutyRoster', src, DutyPlayers)
end)

RegisterNetEvent('ngt-policejob:server:getArrestLog', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    
    if not Player or not isPolice(Player) then return end
    
    MySQL.query('SELECT * FROM police_arrests ORDER BY arrest_date DESC LIMIT 50', {}, function(result)
        TriggerClientEvent('ngt-policejob:client:setArrestLog', src, result)
    end)
end)

RegisterNetEvent('ngt-policejob:server:createArrest', function(suspectId, charges)
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    local Suspect = QBCore.Functions.GetPlayer(suspectId)
    
    if not Player or not Suspect or not isPolice(Player) then return end
    
    MySQL.insert('INSERT INTO police_arrests (officer_citizenid, suspect_citizenid, charges) VALUES (?, ?, ?)', {
        Player.PlayerData.citizenid, Suspect.PlayerData.citizenid, json.encode(charges)
    })
    
    TriggerClientEvent('QBCore:Notify', src, 'Arrest logged successfully', 'success')
end)

-- Utility Functions
function isPolice(Player)
    if not Player then return false end
    for _, job in pairs(Config.PoliceJobs) do
        if Player.PlayerData.job.name == job then
            return true
        end
    end
    return false
end

function isBoss(Player)
    if not isPolice(Player) then return false end
    for _, grade in pairs(Config.BossGrades) do
        if Player.PlayerData.job.grade.level == grade then
            return true
        end
    end
    return false
end

function isSupervisor(Player)
    if not isPolice(Player) then return false end
    for _, grade in pairs(Config.SupervisorGrades) do
        if Player.PlayerData.job.grade.level == grade then
            return true
        end
    end
    return false
end

-- Player disconnect cleanup
AddEventHandler('playerDropped', function()
    local src = source
    local Player = QBCore.Functions.GetPlayer(src)
    if Player then
        local citizenid = Player.PlayerData.citizenid
        if DutyPlayers[citizenid] then
            -- Update duty time on disconnect
            MySQL.query('SELECT session_start FROM police_duty_time WHERE citizenid = ?', {citizenid}, function(result)
                if result[1] and result[1].session_start then
                    local sessionTime = os.time() - result[1].session_start
                    MySQL.update('UPDATE police_duty_time SET total_time = total_time + ?, session_start = NULL WHERE citizenid = ?', {
                        sessionTime, citizenid
                    })
                end
            end)
            DutyPlayers[citizenid] = nil
            TriggerClientEvent('ngt-policejob:client:updateDutyRoster', -1, DutyPlayers)
        end
    end
end)
