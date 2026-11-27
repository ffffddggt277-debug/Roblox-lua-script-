section("Brookhaven places")

do
    -- These names are searched in the currently streamed map, not fixed coordinates.
    -- A place can be absent or renamed by the game.
    local places = {
        {label = "Police station", names = {"police station", "police"}},
        {label = "Hospital", names = {"hospital", "medical"}},
        {label = "School", names = {"school"}},
        {label = "Bank", names = {"bank"}},
        {label = "Fire station", names = {"fire station", "fire department"}},
        {label = "Town hall", names = {"town hall", "townhall"}},
        {label = "Church", names = {"church"}},
        {label = "Motel", names = {"motel"}},
        {label = "Grocery store", names = {"grocery", "supermarket"}},
        {label = "Airport", names = {"airport"}},
        {label = "Subway", names = {"subway", "metro"}},
        {label = "Arcade", names = {"arcade"}},
        {label = "Daycare", names = {"daycare", "day care"}},
        {label = "Stables", names = {"stables", "stable"}},
        {label = "Campground", names = {"campground", "camp site"}},
        {label = "Mall", names = {"mall"}},
        {label = "Beach", names = {"beach"}},
        {label = "Lake", names = {"lake"}},
        {label = "Cemetery", names = {"cemetery", "graveyard"}},
        {label = "Library", names = {"library"}},
        {label = "Restaurant", names = {"restaurant"}},
        {label = "Bus station", names = {"bus station", "bus stop"}},
    }

    local function position(object)
        if object:IsA("BasePart") then return object.CFrame end
        if object:IsA("Model") then return object:GetPivot() end
        return nil
    end

    local function goToPlace(place)
        local root = extra.root()
        if not root then return end
        local best, bestScore, bestDistance
        for _, object in ipairs(Workspace:GetDescendants()) do
            local name = object.Name:lower()
            for _, candidate in ipairs(place.names) do
                local exact = name == candidate
                local partial = not exact and name:find(candidate, 1, true)
                if exact or partial then
                    local cf = position(object)
                    if cf then
                        local distance = (cf.Position - root.Position).Magnitude
                        local score = exact and 2 or 1
                        if not bestScore or score > bestScore or (score == bestScore and distance < bestDistance) then
                            best, bestScore, bestDistance = cf, score, distance
                        end
                    end
                end
            end
        end
        if best then
            teleport(best * CFrame.new(0, 5, 0))
        else
            notify("Place not found in loaded map: " .. place.label)
        end
    end

    for _, place in ipairs(places) do
        local destination = place
        button("Find " .. destination.label, function()
            goToPlace(destination)
        end)
    end
end
