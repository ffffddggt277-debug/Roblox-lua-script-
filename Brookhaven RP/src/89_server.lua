section("Server info")

do
    button("Show place ID", function()
        notify("Place ID: " .. tostring(game.PlaceId))
    end)

    button("Copy place ID", function()
        extra.copy(game.PlaceId)
    end)

    button("Show server job ID", function()
        local job = tostring(game.JobId or "")
        notify(job ~= "" and ("Server ID: " .. job) or "Server ID unavailable")
    end)

    button("Copy server job ID", function()
        local job = tostring(game.JobId or "")
        if job == "" then notify("Server ID unavailable"); return end
        extra.copy(job)
    end)

    button("Show player count", function()
        notify("Players: " .. #Players:GetPlayers() .. " / " .. tostring(Players.MaxPlayers))
    end)

    button("List players in server", function()
        local names = {}
        for _, target in ipairs(Players:GetPlayers()) do table.insert(names, target.Name) end
        table.sort(names)
        notify(#names > 0 and table.concat(names, ", ") or "No players available")
    end)

    button("Show your account name", function()
        notify("Username: " .. player.Name .. " | Display: " .. player.DisplayName)
    end)

    button("Copy your user ID", function()
        extra.copy(player.UserId)
    end)

    button("Show game version", function()
        notify("Place version: " .. tostring(game.PlaceVersion))
    end)

    button("Show network ping", function()
        local ok, value = pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValueString()
        end)
        notify(ok and ("Ping: " .. tostring(value)) or "Ping unavailable")
    end)
end
