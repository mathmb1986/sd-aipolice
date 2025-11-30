Bridge = Bridge or {}

Bridge.name = "standalone"
Bridge.playerName = "notset"

local isServer = IsDuplicityVersion()

-- Debug Print commun
local function debug(msg)
    if Config.Debug then
        print(("[sd-aipolice][Bridge][%s] %s"):format(isServer and "SV" or "CL", tostring(msg)))
    end
end


----------------------------------------------------------------
--  Helper : savoir si un joueur est policier
--  Compatible QBCore, ESX, standalone
----------------------------------------------------------------
function Bridge.IsPlayerCop(src)
    local framework = Bridge.name
    local jobName = nil
    local onDuty = nil

    --------------------------------------------------------
    -- QBCore
    --------------------------------------------------------
    if framework == "QBCore" then
        local p = Bridge.Core.Functions.GetPlayer(src)
        if not p then return false end

        local job = p.PlayerData and p.PlayerData.job
        if job then
            jobName = job.name
            onDuty = job.onduty or job.onDuty or job.isOnDuty
        end

    --------------------------------------------------------
    -- ESX
    --------------------------------------------------------
    elseif framework == "ESX" then
        local xPlayer = Bridge.Core.GetPlayerFromId(src)
        if not xPlayer then return false end

        local job = xPlayer.job or (xPlayer.getJob and xPlayer.getJob())
        if type(job) == "table" then
            jobName = job.name
            onDuty = job.onDuty or job.onduty  -- ESX Legacy duty
        end

    --------------------------------------------------------
    -- Standalone ? aucun job
    --------------------------------------------------------
    else
        return false
    end

    --------------------------------------------------------
    -- Vérifier la config PoliceJobs
    --------------------------------------------------------
    for _, cfg in pairs(Config.PoliceJobs) do
        if jobName == cfg.job then
            if cfg.dutyCheck then
                if onDuty == nil then
                    return true   -- Framework ne gère pas duty ? on assume true
                end
                return onDuty == true
            else
                return true
            end
        end
    end

    return false
end




-- =====================================================================
--  SERVEUR
-- =====================================================================
if isServer then
    local Core = nil

    -- -------------------------------------------------------------
    --  QBCore (serveur)
    -- -------------------------------------------------------------
    if Config.Framework == "QBCore" then
        Bridge.name = "QBCore"
        Core = exports["qb-core"]:GetCoreObject()
        Bridge.Core = Core

        -- Renvoie la liste des joueurs QBCore (QBPlayers)
        Bridge.GetPlayers = function()
            return Core.Functions.GetQBPlayers()
        end

        -- Wrapper CreateCallback
        Bridge.RegisterCallback = function(name, handler)
            Core.Functions.CreateCallback(name, handler)
        end

    -- -------------------------------------------------------------
    --  ESX (serveur)
    -- -------------------------------------------------------------
    elseif Config.Framework == "ESX" then
        Bridge.name = "ESX"
        local ESX = nil

        -- Nouvelle méthode ESX (exports)
        local ok, obj = pcall(function()
            if exports["es_extended"] and exports["es_extended"].getSharedObject then
                return exports["es_extended"]:getSharedObject()
            end
        end)
        if ok and obj then
            ESX = obj
        end

        -- Ancienne méthode (event)
        if ESX == nil then
            TriggerEvent('esx:getSharedObject', function(o) ESX = o end)
        end

        Bridge.Core = ESX

        Bridge.GetPlayers = function()
            if not ESX then return {} end

            -- ESX Legacy récent : GetExtendedPlayers
            if ESX.GetExtendedPlayers then
                return ESX.GetExtendedPlayers()
            end

            -- Compat old ESX : GetPlayers() + GetPlayerFromId()
            local list = {}
            if ESX.GetPlayers then
                for _, src in ipairs(ESX.GetPlayers()) do
                    local xPlayer = ESX.GetPlayerFromId(src)
                    if xPlayer then table.insert(list, xPlayer) end
                end
            end
            return list
        end

        Bridge.RegisterCallback = function(name, handler)
            ESX.RegisterServerCallback(name, handler)
        end

    -- -------------------------------------------------------------
    --  Standalone (serveur)
    -- -------------------------------------------------------------
    else
        Bridge.name = "standalone"
        Bridge.Core = nil

        Bridge.GetPlayers = function()
            return {}
        end

        -- Pas de vrai système de callback pour standalone (inutile ici)
        Bridge.RegisterCallback = function(name, handler)
            debug(("RegisterCallback '%s' ignoré en standalone."):format(name))
        end
    end

    ----------------------------------------------------------------
    --  Fonction utilitaire : compter les flics en ligne
    ----------------------------------------------------------------
    function Bridge.CountCopsOnline()
        local amount = 0
        local players = Bridge.GetPlayers() or {}

        for _, p in pairs(players) do
            local jobName, onDuty

            if Bridge.name == "QBCore" then
                local job = p.PlayerData and p.PlayerData.job
                if job then
                    jobName = job.name
                    onDuty  = job.onduty or job.onDuty or job.isOnDuty
                end

            elseif Bridge.name == "ESX" then
                local job = p.job
                if job == nil and p.getJob then
                    job = p.getJob()
                end

                if type(job) == "table" then
                    jobName = job.name
                    onDuty  = job.onDuty or job.onduty  -- ESX Legacy duty
                end

            else
                -- standalone : aucun job
                jobName = nil
                onDuty  = false
            end

            if jobName then
                for _, cfg in pairs(Config.PoliceJobs or {}) do
                    if jobName == cfg.job then
                        if cfg.dutyCheck then
                            -- Si le framework n’a pas de notion de "duty", on considère qu’il est en service
                            if onDuty == nil then
                                amount = amount + 1
                            elseif onDuty then
                                amount = amount + 1
                            end
                        else
                            amount = amount + 1
                        end
                    end
                end
            end
        end

        return amount
    end

-- =====================================================================
--  CLIENT
-- =====================================================================
else
    local Core = nil

    -- -------------------------------------------------------------
    --  QBCore (client)
    -- -------------------------------------------------------------
    if Config.Framework == "QBCore" then
        Bridge.name = "QBCore"
        Core = exports["qb-core"]:GetCoreObject()
        Bridge.Core = Core

        Bridge.TriggerCallback = function(name, cb, ...)
            if Core and Core.Functions and Core.Functions.TriggerCallback then
                Core.Functions.TriggerCallback(name, cb, ...)
            else
                debug("TriggerCallback QBCore introuvable, retour 0.")
                cb(0)
            end
        end

        Bridge.GetVehicles = function()
            if Core and Core.Functions and Core.Functions.GetVehicles then
                return Core.Functions.GetVehicles()
            end
            return GetGamePool("CVehicle")
        end

    -- -------------------------------------------------------------
    --  ESX (client)
    -- -------------------------------------------------------------
    elseif Config.Framework == "ESX" then
        Bridge.name = "ESX"
        local ESX = nil

        -- exports
        local ok, obj = pcall(function()
            if exports["es_extended"] and exports["es_extended"].getSharedObject then
                return exports["es_extended"]:getSharedObject()
            end
        end)
        if ok and obj then
            ESX = obj
        end

        -- event
        if ESX == nil then
            CreateThread(function()
                while ESX == nil do
                    TriggerEvent('esx:getSharedObject', function(o) ESX = o end)
                    Wait(50)
                end
            end)
        end

        Bridge.Core = ESX

        Bridge.TriggerCallback = function(name, cb, ...)
            if ESX and ESX.TriggerServerCallback then
                ESX.TriggerServerCallback(name, cb, ...)
            else
                debug("TriggerServerCallback ESX introuvable, retour 0.")
                cb(0)
            end
        end

        Bridge.GetVehicles = function()
            -- ESX n’a pas d’équivalent QBCore.GetVehicles, on utilise le pool natif
            return GetGamePool("CVehicle")
        end

    -- -------------------------------------------------------------
    --  Standalone (client)
    -- -------------------------------------------------------------
    else
        Bridge.name = "standalone"
        Bridge.Core = nil

        Bridge.TriggerCallback = function(name, cb, ...)
            -- Ici, on « simule » la callback pour notre script (pas de framework)
            if name == 'phade-aipolice:server:GetCops' then
                cb(0)
            else
                debug(("Callback %s ignorée en standalone."):format(name))
                cb(nil)
            end
        end

        Bridge.GetVehicles = function()
            return GetGamePool("CVehicle")
        end
    end

    ----------------------------------------------------------------
    -- Helper pour récupérer le job local (facultatif, utile si tu veux)
    ----------------------------------------------------------------
    function Bridge.GetLocalJob()
        if Bridge.name == "QBCore" and Bridge.Core then
            local pdata = Bridge.Core.Functions.GetPlayerData()
            return pdata and pdata.job or nil

        elseif Bridge.name == "ESX" and Bridge.Core and Bridge.Core.GetPlayerData then
            local pdata = Bridge.Core.GetPlayerData()
            return pdata and pdata.job or nil
        end

        return nil
    end
end
