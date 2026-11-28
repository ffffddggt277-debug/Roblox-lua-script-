-- Client-side vehicle flight. Network ownership and the game's controls may limit it.
do
    local flySpeed = 60
    local flySpeedBox = inputBox("Car flight speed (1-150)", "60")
    local flyUp, flyDown, upInput, downInput = false, false, nil, nil

    button("Set car flight speed", function()
        local number = extra.number(flySpeedBox, 1, 150)
        if number then flySpeed = number; notify("Car flight speed set") end
    end)

    toggle("Fly current car", "carFly", function(enabled)
        if enabled then
            if not extra.seat() then error("Sit in a VehicleSeat first") end
            if flags.nitro then setters.nitro(false) end
            if flags.fly then setters.fly(false) end
        else
            flyUp, flyDown, upInput, downInput = false, false, nil, nil
        end
    end)

    local upButton = button("Hold car flight UP", function() end)
    local downButton = button("Hold car flight DOWN", function() end)
    connect(upButton.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flyUp = true; upInput = input end
    end)
    connect(upButton.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flyUp = false; upInput = nil end
    end)
    connect(downButton.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flyDown = true; downInput = input end
    end)
    connect(downButton.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flyDown = false; downInput = nil end
    end)
    connect(UserInputService.InputBegan, function(input, processed)
        if processed or UserInputService:GetFocusedTextBox() then return end
        if input.KeyCode == Enum.KeyCode.Space then flyUp = true end
        if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then flyDown = true end
    end)
    connect(UserInputService.InputEnded, function(input)
        if input == upInput then flyUp = false; upInput = nil end
        if input == downInput then flyDown = false; downInput = nil end
        if input.KeyCode == Enum.KeyCode.Space then flyUp = false end
        if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then flyDown = false end
    end)

    connect(RunService.Heartbeat, function()
        if not flags.carFly then return end
        local _, humanoid = characterParts()
        local seat = humanoid and humanoid.SeatPart
        if not seat or not seat:IsA("VehicleSeat") then
            setters.carFly(false)
            notify("Car flight stopped: leave seat")
            return
        end
        local camera = Workspace.CurrentCamera
        local look = camera and camera.CFrame.LookVector or seat.CFrame.LookVector
        local flat = Vector3.new(look.X, 0, look.Z)
        if flat.Magnitude < 0.01 then flat = Vector3.new(0, 0, -1) end
        flat = flat.Unit
        local right = Vector3.new(-flat.Z, 0, flat.X)
        local direction = flat * seat.ThrottleFloat + right * seat.SteerFloat
            + Vector3.new(0, (flyUp and 1 or 0) - (flyDown and 1 or 0), 0)
        if direction.Magnitude > 1 then direction = direction.Unit end
        seat.AssemblyLinearVelocity = direction * flySpeed
    end)
end
