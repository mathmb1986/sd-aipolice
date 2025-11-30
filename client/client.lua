local Bridge = Bridge or {}

local setCopsOnline = false
local setCopsOffline = false

--------------------------------------------------------------------
-- Appliquer un niveau de recherche (wrapper export)
--------------------------------------------------------------------
function ApplyWantedLevel(level)
    Citizen.CreateThread(function()
        Bridge.TriggerCallback("phade-aipolice:server:GetCops", function(copCount)
            if copCount == 0 then
                local wantedLevel = GetPlayerWantedLevel(PlayerId())
                local newWanted = wantedLevel + level
                if newWanted > Config.MaxWantedLevel then
                    newWanted = Config.MaxWantedLevel
                end

                ClearPlayerWantedLevel(PlayerId())
                SetPlayerWantedLevelNow(PlayerId(), false)
                Citizen.Wait(10)

                SetPlayerWantedLevel(PlayerId(), newWanted, false)
                SetPlayerWantedLevelNow(PlayerId(), false)
                -- Après avoir appliqué SetPlayerWantedLevelNow(...)
                TriggerEvent('sd-aipolice:wantedLevelUpdated', newWanted)

                local playerVehicle = GetVehiclePedIsIn(PlayerPedId(), true)
                if playerVehicle ~= 0 then
                    SetVehicleIsWanted(playerVehicle, true)
                end
            end
        end)
    end)
end

exports('ApplyWantedLevel', ApplyWantedLevel)


--------------------------------------------------------------------
-- Event handlers configurables (Config.PoliceEventHandlers)
--------------------------------------------------------------------
if Config.PoliceEventHandlers ~= nil then
    for k, _ in pairs(Config.PoliceEventHandlers) do
        AddEventHandler(Config.PoliceEventHandlers[k].event, function()
            ApplyWantedLevel(Config.PoliceEventHandlers[k].wantedLevel)
        end)
    end
end

--------------------------------------------------------------------
-- Sync cops count depuis le serveur
--------------------------------------------------------------------
RegisterNetEvent('phade-aipolice:refresh', function(amountCops)
    if amountCops > 0 and not setCopsOnline then
        setCopsOnline = true
        setCopsOffline = false

        -- Ces events sont spécifiques QBCore, mais inoffensifs si inexistants
        TriggerEvent('qb-smallresources:client:CopsOnline')
        TriggerEvent('phade-aipolice:client:SetCopsOnline')

    elseif amountCops == 0 and not setCopsOffline then
        setCopsOffline = true
        setCopsOnline = false

        TriggerEvent('phade-aipolice:client:SetCopsOffline')
        TriggerEvent('qb-smallresources:client:CopsOffline')
    end
end)

--------------------------------------------------------------------
-- Demande explicite d’appliquer un wanted level depuis autre script
--------------------------------------------------------------------
RegisterNetEvent('phade-aipolice:client:ApplyWantedLevel', function(level)
    Bridge.TriggerCallback("phade-aipolice:server:GetCops", function(copCount)
        if copCount > 0 then
            -- Si des policiers joueurs sont en ligne, on laisse la logique normale
            ApplyWantedLevel(0)
        else
            -- Sinon, on fait intervenir l’IA police
            ApplyWantedLevel(level)
        end
    end)
end)

--------------------------------------------------------------------
-- Mode "police offline" : IA police activée
--------------------------------------------------------------------
RegisterNetEvent('phade-aipolice:client:SetCopsOffline', function()
    SetAudioFlag("PoliceScannerDisabled", false)
    SetCreateRandomCops(true)
    SetCreateRandomCopsNotOnScenarios(true)
    SetCreateRandomCopsOnScenarios(true)
    DistantCopCarSirens(false)

    for _, v in pairs(Config.DispatchTypes) do
        if v.enable then
            EnableDispatchService(v.dispatchType, true)
        else
            EnableDispatchService(v.dispatchType, false)
        end
    end

    SetMaxWantedLevel(Config.MaxWantedLevel)
end)

--------------------------------------------------------------------
-- Mode "police online" : IA police désactivée
--------------------------------------------------------------------
RegisterNetEvent('phade-aipolice:client:SetCopsOnline', function()
    SetAudioFlag("PoliceScannerDisabled", true)
    SetCreateRandomCops(false)
    SetCreateRandomCopsNotOnScenarios(false)
    SetCreateRandomCopsOnScenarios(false)
    DistantCopCarSirens(false)

    for i = 1, 15 do
        EnableDispatchService(i, false)
    end

    SetMaxWantedLevel(0)

    if Config.RemoveVehicleGenerators then
        RemoveVehiclesFromGeneratorsInArea(335.2616 - 300.0, -1432.455 - 300.0, 46.51 - 300.0, 335.2616 + 300.0, -1432.455 + 300.0, 346.51)
        RemoveVehiclesFromGeneratorsInArea(441.8465 - 500.0, -987.99 - 500.0, 30.68 -500.0, 441.8465 + 500.0, -987.99 + 500.0, 30.68 + 500.0)
        RemoveVehiclesFromGeneratorsInArea(316.79 - 300.0, -592.36 - 300.0, 43.28 - 300.0, 316.79 + 300.0, -592.36 + 300.0, 43.28 + 300.0)
        RemoveVehiclesFromGeneratorsInArea(-2150.44 - 500.0, 3075.99 - 500.0, 32.8 - 500.0, -2150.44 + 500.0, -3075.99 + 500.0, 32.8 + 500.0)
        RemoveVehiclesFromGeneratorsInArea(-1108.35 - 300.0, 4920.64 - 300.0, 217.2 - 300.0, -1108.35 + 300.0, 4920.64 + 300.0, 217.2 + 300.0)
        RemoveVehiclesFromGeneratorsInArea(-458.24 - 300.0, 6019.81 - 300.0, 31.34 - 300.0, -458.24 + 300.0, 6019.81 + 300.0, 31.34 + 300.0)
        RemoveVehiclesFromGeneratorsInArea(1854.82 - 300.0, 3679.4 - 300.0, 33.82 - 300.0, 1854.82 + 300.0, 3679.4 + 300.0, 33.82 + 300.0)
        RemoveVehiclesFromGeneratorsInArea(-724.46 - 300.0, -1444.03 - 300.0, 5.0 - 300.0, -724.46 + 300.0, -1444.03 + 300.0, 5.0 + 300.0)
    end
end)

--------------------------------------------------------------------
-- Gestion des véhicules de poursuite IA quand cops offline
--------------------------------------------------------------------
CreateThread(function()
    local taskedVehicles = {}

    while true do
        -- Si le joueur a un wanted level et qu’il n’y a pas de policiers joueurs
        if GetPlayerWantedLevel(PlayerId()) >= 1 and setCopsOffline then
            local allVehicles = Bridge.GetVehicles()

            for _, v in pairs(allVehicles) do
                -- emergency vehicle class
                if GetVehicleClass(v) == 18 then
                    CreateThread(function()
                        local carPos = GetEntityCoords(v)
                        local policeInCar = GetPedInVehicleSeat(v, -1)

                        if policeInCar and policeInCar ~= 0 then
                            -- Certains véhicules ne font que poursuivre/ramer
                            if Config.EnablePursitOnlyVehicleOccurence and v % Config.PursiutCarModulo == 0 then
                                TaskVehicleChase(policeInCar, PlayerPedId())
                                SetTaskVehicleChaseBehaviorFlag(policeInCar, 1, true)  -- ramming / PIT
                                SetSirenKeepOn(v, true)
                                taskedVehicles[v] = policeInCar
                            end

                            -- "Cameraman" invisible pour que le cône de vision fonctionne
                            local carheading = GetEntityHeading(policeInCar)
                            local cameraman = CreatePed(0, GetHashKey('s_m_y_cop_01'),
                                carPos.x, carPos.y, carPos.z + 10.0, carheading, true, false)

                            SetPedAsCop(cameraman)
                            SetEntityInvincible(cameraman, true)
                            SetEntityVisible(cameraman, false, 0)
                            SetEntityCompletelyDisableCollision(cameraman, true, false)
                            SetPedAiBlipHasCone(cameraman, false)

                            Wait(250)
                            DeletePed(cameraman)
                        end
                    end)
                end
            end

            Wait(200)
        else
            -- Si le wanted baisse ou que des policiers joueurs se connectent,
            -- on remet les véhicules en "cruise"
            for car, driver in pairs(taskedVehicles) do
                TaskVehicleMission(driver, car, nil, 1, 0.0, 0, 0.0, 0.0, false)
                SetSirenKeepOn(car, false)
            end

            taskedVehicles = {}
            Wait(5000)
        end
    end
end)
