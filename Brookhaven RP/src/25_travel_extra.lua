section("Waypoints")

do
    local nameBox = inputBox("Waypoint name")
    button("Save named waypoint", function()
        local root = extra.root()
        local name = nameBox.Text:match("^%s*(.-)%s*$")
        if not root then return end
        if name == "" or #name > 40 then
            notify("Enter a waypoint name (1-40 characters)")
            return
        end
        extra.waypoints[name:lower()] = root.CFrame
        notify("Waypoint saved for this session: " .. name)
    end)

    button("Go to named waypoint", function()
        local name = nameBox.Text:match("^%s*(.-)%s*$"):lower()
        local point = extra.waypoints[name]
        if point then
            teleport(point)
        else
            notify("Waypoint not found")
        end
    end)

    button("Delete named waypoint", function()
        local name = nameBox.Text:match("^%s*(.-)%s*$"):lower()
        if extra.waypoints[name] then
            extra.waypoints[name] = nil
            notify("Waypoint deleted")
        else
            notify("Waypoint not found")
        end
    end)

    button("List waypoint names", function()
        local names = {}
        for name in pairs(extra.waypoints) do table.insert(names, name) end
        table.sort(names)
        notify(#names > 0 and table.concat(names, ", ") or "No waypoints saved")
    end)

    button("Clear all waypoints", function()
        table.clear(extra.waypoints)
        notify("Waypoints cleared")
    end)

    button("Copy current coordinates", function()
        local root = extra.root()
        if root then
            local p = root.Position
            extra.copy(string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z))
        end
    end)

    button("Show current coordinates", function()
        local root = extra.root()
        if root then
            local p = root.Position
            notify(string.format("X %.1f | Y %.1f | Z %.1f", p.X, p.Y, p.Z))
        end
    end)
end

section("Places")

do
    local query = inputBox("Loaded object name")
    button("Go to named map object", function()
        local term = query.Text:match("^%s*(.-)%s*$"):lower()
        if term == "" then
            notify("Enter an object name")
            return
        end
        local root = extra.root()
        if not root then return end
        local best, distance
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("BasePart") and object.Name:lower():find(term, 1, true) then
                local d = (object.Position - root.Position).Magnitude
                if not distance or d < distance then
                    best, distance = object, d
                end
            end
        end
        if best then
            teleport(best.CFrame * CFrame.new(0, 4, 0))
        else
            notify("No loaded part matches that name")
        end
    end)

    button("Go to nearest spawn point", function()
        local root = extra.root()
        if not root then return end
        local best, distance
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("SpawnLocation") then
                local d = (object.Position - root.Position).Magnitude
                if not distance or d < distance then best, distance = object, d end
            end
        end
        if best then
            teleport(best.CFrame * CFrame.new(0, 4, 0))
        else
            notify("No loaded spawn point found")
        end
    end)
end
