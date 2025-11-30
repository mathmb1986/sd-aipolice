-- SERVEUR : compte les policiers en ligne et met à jour les clients
-- Utilise Bridge.CountCopsOnline() pour rester compatible multi-framework

local Bridge = Bridge or {}

CreateThread(function()
    while true do
        local amount = 0
        if Bridge and Bridge.CountCopsOnline then
            amount = Bridge.CountCopsOnline()
        end

        TriggerClientEvent('phade-aipolice:refresh', -1, amount)
        Wait(1 * 60 * 1000) -- 1 minute
    end
end)

-- Callback serveur pour obtenir le nombre de flics (utilisée par le client)
if Bridge and Bridge.RegisterCallback then
    Bridge.RegisterCallback('phade-aipolice:server:GetCops', function(source, cb)
        local amount = 0
        if Bridge and Bridge.CountCopsOnline then
            amount = Bridge.CountCopsOnline()
        end
        cb(amount)
    end)
else
    -- Fallback standalone : simple event si jamais
    RegisterNetEvent('phade-aipolice:server:GetCops', function()
        local src = source
        local amount = 0
        if Bridge and Bridge.CountCopsOnline then
            amount = Bridge.CountCopsOnline()
        end
        TriggerClientEvent('phade-aipolice:client:GetCopsResponse', src, amount)
    end)
end
