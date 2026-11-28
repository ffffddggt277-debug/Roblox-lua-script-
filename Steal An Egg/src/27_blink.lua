section("Quick movement")

do
    local distanceBox = inputBox("Distance in studs (1-100)", "10")

    local function move(x, y, z)
        local distance = extra.number(distanceBox, 1, 100)
        local root = extra.root()
        if not distance or not root then return end
        local offset = CFrame.new(x * distance, y * distance, z * distance)
        teleport(root.CFrame * offset)
    end

    button("Move forward by distance", function()
        move(0, 0, -1)
    end)

    button("Move backward by distance", function()
        move(0, 0, 1)
    end)

    button("Move left by distance", function()
        move(-1, 0, 0)
    end)

    button("Move right by distance", function()
        move(1, 0, 0)
    end)

    button("Move upward by distance", function()
        move(0, 1, 0)
    end)

    button("Move downward by distance", function()
        move(0, -1, 0)
    end)

    button("Undo last teleport", function()
        if lastTeleport then
            teleport(lastTeleport)
        else
            notify("No teleport to undo")
        end
    end)

    button("Copy last teleport origin", function()
        if not lastTeleport then
            notify("No teleport origin saved")
            return
        end
        local point = lastTeleport.Position
        extra.copy(string.format("%.1f, %.1f, %.1f", point.X, point.Y, point.Z))
    end)
end
