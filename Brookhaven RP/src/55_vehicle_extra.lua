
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

    local savedCarPosition
    local function vehicleModel(seat)
        local ancestor = seat.Parent
        local model
        while ancestor and ancestor ~= Workspace do
            if ancestor:IsA("Model") then model = ancestor end
            ancestor = ancestor.Parent
        end
        return model
    end

    button("Save vehicle position", function()
        local seat = extra.seat()
        local model = seat and vehicleModel(seat)
        if not model then notify("Vehicle model not found"); return end
        savedCarPosition = model:GetPivot()
        notify("Vehicle position saved for this session")
    end)

    button("Return vehicle to saved position", function()
        local seat = extra.seat()
        local model = seat and vehicleModel(seat)
        if not model then notify("Vehicle model not found"); return end
        if not savedCarPosition then notify("Save a vehicle position first"); return end
        model:PivotTo(savedCarPosition)
        notify("Vehicle teleport requested")
    end)

    button("Upright vehicle", function()
        local seat = extra.seat()
        local model = seat and vehicleModel(seat)
        if not model then notify("Vehicle model not found"); return end
        local pivot = model:GetPivot()
        local direction = Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
        if direction.Magnitude < 0.01 then direction = Vector3.new(0, 0, -1) end
        local position = pivot.Position + Vector3.new(0, 3, 0)
        model:PivotTo(CFrame.lookAt(position, position + direction))
        seat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        seat.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        notify("Vehicle upright requested")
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
