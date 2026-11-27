section("Rejoin")

do
    local function teleportService()
        local ok, service = pcall(function()
            return game:GetService("TeleportService")
        end)
        if not ok or not service then
            notify("TeleportService is unavailable")
            return nil
        end
        return service
    end

    button("Rejoin current server", function()
        local service = teleportService()
        local job = game.JobId
        if not service then return end
        if type(job) ~= "string" or job == "" then
            notify("Current server ID unavailable")
            return
        end
        local ok = pcall(function()
            service:TeleportToPlaceInstance(game.PlaceId, job, player)
        end)
        notify(ok and "Rejoin requested" or "Rejoin request failed")
    end)

    button("Rejoin experience", function()
        local service = teleportService()
        if not service then return end
        local ok = pcall(function()
            service:Teleport(game.PlaceId, player)
        end)
        notify(ok and "Teleport requested" or "Teleport request failed")
    end)
end
