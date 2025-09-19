local QBCore = exports['qb-core']:GetCoreObject()

-- Evidence system
local evidenceBags = {}
local currentEvidence = {}

RegisterNetEvent('ngt-policejob:client:createEvidenceBag', function()
    if not isPolice() then return end
    
    local playerPed = PlayerPedId()
    local coords = GetEntityCoords(playerPed)
    
    local input = exports['qb-input']:ShowInput({
        header = "Evidence Bag",
        submitText = "Create",
        inputs = {
            {
                text = "Evidence Type",
                name = "evidenceType",
                type = "text",
                isRequired = true
            },
            {
                text = "Description",
                name = "description", 
                type = "text",
                isRequired = true
            },
            {
                text = "Case Number",
                name = "caseNumber",
                type = "text",
                isRequired = false
            }
        }
    })
    
    if input then
        local evidenceData = {
            type = input.evidenceType,
            description = input.description,
            caseNumber = input.caseNumber or "N/A",
            coords = coords,
            officer = QBCore.Functions.GetPlayerData().citizenid,
            timestamp = os.time()
        }
        
        TriggerServerEvent('ngt-policejob:server:createEvidence', evidenceData)
    end
end)

RegisterNetEvent('ngt-policejob:client:collectEvidence', function(evidenceId)
    if not isPolice() then return end
    
    local playerPed = PlayerPedId()
    
    -- Play collection animation
    RequestAnimDict("mp_common")
    while not HasAnimDictLoaded("mp_common") do
        Wait(100)
    end
    
    TaskPlayAnim(playerPed, "mp_common", "givetake1_a", 8.0, -8.0, 3000, 0, 0, false, false, false)
    
    QBCore.Functions.Progressbar("collect_evidence", "Collecting evidence...", 3000, false, true, {
        disableMovement = true,
        disableCarMovement = true,
        disableMouse = false,
        disableCombat = true,
    }, {}, {}, {}, function() -- Done
        ClearPedTasks(playerPed)
        TriggerServerEvent('ngt-policejob:server:collectEvidence', evidenceId)
        QBCore.Functions.Notify('Evidence collected', 'success')
    end, function() -- Cancel
        ClearPedTasks(playerPed)
        QBCore.Functions.Notify('Collection cancelled', 'error')
    end)
end)

RegisterNetEvent('ngt-policejob:client:spawnEvidenceBag', function(evidenceId, coords, data)
    local evidenceBag = CreateObject(GetHashKey('prop_cs_heist_bag_02'), coords.x, coords.y, coords.z, true, true, true)
    PlaceObjectOnGroundProperly(evidenceBag)
    FreezeEntityPosition(evidenceBag, true)
    
    evidenceBags[evidenceId] = evidenceBag
    
    -- Add QB-Target interaction if enabled
    if Config.UseTarget then
        exports['qb-target']:AddTargetEntity(evidenceBag, {
            options = {
                {
                    type = "client",
                    event = "ngt-policejob:client:collectEvidence",
                    icon = "fas fa-hand-holding",
                    label = "Collect Evidence",
                    evidenceId = evidenceId,
                    canInteract = function()
                        return isPolice()
                    end
                },
                {
                    type = "client",
                    event = "ngt-policejob:client:examineEvidence", 
                    icon = "fas fa-search",
                    label = "Examine Evidence",
                    evidenceId = evidenceId
                }
            },
            distance = 2.0
        })
    end
end)

RegisterNetEvent('ngt-policejob:client:removeEvidenceBag', function(evidenceId)
    if evidenceBags[evidenceId] then
        if Config.UseTarget then
            exports['qb-target']:RemoveTargetEntity(evidenceBags[evidenceId])
        end
        DeleteEntity(evidenceBags[evidenceId])
        evidenceBags[evidenceId] = nil
    end
end)

RegisterNetEvent('ngt-policejob:client:examineEvidence', function(data)
    local evidenceId = data.evidenceId
    TriggerServerEvent('ngt-policejob:server:getEvidenceDetails', evidenceId)
end)

RegisterNetEvent('ngt-policejob:client:showEvidenceDetails', function(evidence)
    local evidenceMenu = {
        {
            header = "Evidence Details",
            isMenuHeader = true
        },
        {
            header = "Type: " .. evidence.evidence_type,
            txt = "Description: " .. evidence.description
        },
        {
            header = "Case Number: " .. (evidence.case_number or "N/A"),
            txt = "Collected: " .. os.date("%m/%d/%Y %H:%M", evidence.collected_date)
        },
        {
            header = "Officer: " .. evidence.officer_name,
            txt = "Location: " .. evidence.location
        },
        {
            header = "Close",
            params = {
                event = "qb-menu:client:closeMenu"
            }
        }
    }
    
    exports['qb-menu']:openMenu(evidenceMenu)
end)

-- Evidence blips on map for police
CreateThread(function()
    while true do
        if isPolice() and isOnDuty then
            TriggerServerEvent('ngt-policejob:server:getNearbyEvidence')
        end
        Wait(30000) -- Check every 30 seconds
    end
end)

RegisterNetEvent('ngt-policejob:client:updateEvidenceBlips', function(evidenceList)
    -- Remove existing evidence blips
    for k, v in pairs(currentEvidence) do
        if DoesBlipExist(v.blip) then
            RemoveBlip(v.blip)
        end
    end
    currentEvidence = {}
    
    -- Create new evidence blips
    for k, v in pairs(evidenceList) do
        local blip = AddBlipForCoord(v.coords.x, v.coords.y, v.coords.z)
        SetBlipSprite(blip, 432)
        SetBlipColour(blip, 5)
        SetBlipScale(blip, 0.8)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString("Evidence: " .. v.evidence_type)
        EndTextCommandSetBlipName(blip)
        
        currentEvidence[v.id] = {
            blip = blip,
            data = v
        }
    end
end)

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
