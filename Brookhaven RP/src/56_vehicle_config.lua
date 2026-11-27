-- Optional support for vehicles that expose a numeric Configuration.MaxSpeed.
-- The property is changed on the client; the game may ignore or overwrite it.
section("Vehicle configuration")

do
    local currentValue

    local function findSpeedValue(seat)
        local ancestor = seat and seat.Parent
        while ancestor and ancestor ~= Workspace do
            if ancestor:IsA("Model") then
                local configuration = ancestor:FindFirstChild("Configuration")
                local speed = configuration and configuration:FindFirstChild("MaxSpeed")
                if speed and (speed:IsA("NumberValue") or speed:IsA("IntValue")) then
                    return speed
                end
            end
            ancestor = ancestor.Parent
        end
        return nil
    end

    local function resetConfig()
        extra.restore("vehicleConfig")
        currentValue = nil
    end

    local function applySpeed(speed)
        local value = speed:IsA("IntValue") and math.floor(values.vehicle) or values.vehicle
        return extra.set("vehicleConfig", speed, "Value", value)
    end

    toggle("Vehicle configuration speed", "vehicleConfig", function(enabled)
        if not enabled then
            resetConfig()
            return
        end
        local seat = extra.seat()
        local speed = seat and findSpeedValue(seat)
        if not speed then error("No numeric vehicle Configuration.MaxSpeed found") end
        if not applySpeed(speed) then error("Vehicle configuration could not be changed") end
        currentValue = speed
    end)

    button("Show vehicle configuration speed", function()
        local seat = extra.seat()
        if not seat then return end
        local speed = findSpeedValue(seat)
        if speed then
            notify("Configuration.MaxSpeed: " .. tostring(speed.Value))
        else
            notify("No numeric vehicle Configuration.MaxSpeed found")
        end
    end)

    connect(RunService.Heartbeat, function()
        if not flags.vehicleConfig then return end
        local _, humanoid = characterParts()
        local seat = humanoid and humanoid.SeatPart
        if seat and not seat:IsA("VehicleSeat") then seat = nil end
        local speed = seat and findSpeedValue(seat)
        if speed ~= currentValue then
            resetConfig()
            currentValue = speed
        end
        if currentValue then applySpeed(currentValue) end
    end)

    connect(player.CharacterAdded, resetConfig)
    table.insert(extensionCleanups, resetConfig)
end
