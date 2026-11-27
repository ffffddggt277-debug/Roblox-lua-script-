section("Vehicle tools")

do
    local boost = inputBox("Impulse strength (1-200)", "50")
    local function applyImpulse(direction)
        local seat = extra.seat()
        local amount = extra.number(boost, 1, 200)
        if seat and amount then
            seat.AssemblyLinearVelocity = seat.AssemblyLinearVelocity + direction(seat) * amount
            notify("Vehicle impulse requested")
        end
    end

    button("Boost forward", function()
        applyImpulse(function(seat) return seat.CFrame.LookVector end)
    end)

    button("Boost backward", function()
        applyImpulse(function(seat) return seat.CFrame.LookVector * -1 end)
    end)

    button("Boost upward", function()
        applyImpulse(function() return Vector3.new(0, 1, 0) end)
    end)

    button("Brake vehicle", function()
        local seat = extra.seat()
        if seat then
            local velocity = seat.AssemblyLinearVelocity
            seat.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
            notify("Horizontal braking requested")
        end
    end)

    button("Stop vehicle velocity", function()
        local seat = extra.seat()
        if seat then
            seat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            notify("Vehicle stop requested")
        end
    end)

    button("Stop vehicle spin", function()
        local seat = extra.seat()
        if seat then
            seat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            notify("Vehicle spin stop requested")
        end
    end)

    button("Show vehicle speed", function()
        local seat = extra.seat()
        if seat then
            notify(string.format("Speed: %.1f studs/s", seat.AssemblyLinearVelocity.Magnitude))
        end
    end)

    button("Leave vehicle seat", function()
        local humanoid = extra.humanoid()
        if humanoid then
            humanoid.Sit = false
            notify("Leave seat requested")
        end
    end)

    button("Teleport to nearest vehicle seat", function()
        local root = extra.root()
        if not root then return end
        local best, distance
        for _, object in ipairs(Workspace:GetDescendants()) do
            if object:IsA("VehicleSeat") and not object.Occupant then
                local d = (object.Position - root.Position).Magnitude
                if not distance or d < distance then best, distance = object, d end
            end
        end
        if best then
            teleport(best.CFrame * CFrame.new(0, 4, 0))
        else
            notify("No empty vehicle seat is loaded")
        end
    end)

    button("Restore vehicle speed", function()
        if flags.vehicle then setters.vehicle(false) else restoreVehicles() end
        notify("Vehicle speed restored")
    end)

    button("Disable nitro", function()
        if flags.nitro then setters.nitro(false) end
        notify("Nitro disabled")
    end)
end
