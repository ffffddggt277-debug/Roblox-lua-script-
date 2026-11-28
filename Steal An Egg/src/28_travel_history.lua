section("Travel history")

do
    local function step(direction)
        local index = travelHistory.index + direction
        local destination = travelHistory.points[index]
        if not destination then notify(direction < 0 and "No earlier position" or "No later position"); return end
        local character, _, root = characterParts()
        if not character or not root then notify("Character is not ready"); return end
        local origin = root.CFrame
        character:PivotTo(destination)
        lastTeleport = origin
        travelHistory.index = index
        notify("Travel history: " .. index .. "/" .. #travelHistory.points)
    end

    button("Previous travel position", function() step(-1) end)
    button("Next travel position", function() step(1) end)
    button("Show travel history position", function()
        notify("Travel history: " .. travelHistory.index .. "/" .. #travelHistory.points)
    end)
    button("Clear travel history", function()
        table.clear(travelHistory.points)
        travelHistory.index = 0
        notify("Travel history cleared")
    end)
end
