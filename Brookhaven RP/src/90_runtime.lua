connect(UserInputService.JumpRequest, function()
    if flags.infiniteJump then
        local _, humanoid = characterParts()
        if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)
connect(UserInputService.InputBegan, function(input, processed)
    if processed or UserInputService:GetFocusedTextBox() then return end
    if input.KeyCode == Enum.KeyCode.Space then up = true end
    if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then down = true end
end)
connect(UserInputService.InputEnded, function(input)
    if input.KeyCode == Enum.KeyCode.Space then up = false end
    if input.KeyCode == Enum.KeyCode.LeftControl or input.KeyCode == Enum.KeyCode.RightControl then down = false end
end)
connect(player.Idled, function()
    if not flags.antiAfk then return end
    local ok = pcall(function()
        local virtualUser = game:GetService("VirtualUser")
        virtualUser:CaptureController()
        virtualUser:ClickButton2(Vector2.new(0, 0))
    end)
    if not ok then notify("Anti AFK is unavailable in this executor") end
end)
connect(player.CharacterAdded, function()
    stopFly()
    restoreCollisions()
    restoreMovement("all")
    restoreVehicles()
    restoreVisibility()
end)
connect(RunService.Stepped, function()
    local character, humanoid = characterParts()
    if flags.noclip and character then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if collisionOriginals[part] == nil then collisionOriginals[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
    end
    if flags.localInvisible and character then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                if transparencyOriginals[part] == nil then transparencyOriginals[part] = part.LocalTransparencyModifier end
                part.LocalTransparencyModifier = 1
            end
        end
    end
    if humanoid and (flags.speed or flags.jump) then
        if flags.speed then rememberHumanoid(humanoid, "speed"); humanoid.WalkSpeed = values.speed end
        if flags.jump then rememberHumanoid(humanoid, "jump"); humanoid.UseJumpPower = true; humanoid.JumpPower = values.jump end
    end
end)
connect(RunService.Heartbeat, function(dt)
    local _, humanoid, root = characterParts()
    if flags.fly and humanoid and root then
        if flyHumanoid ~= humanoid or not flyVelocity or flyVelocity.Parent ~= root then
            stopFly()
            rememberHumanoid(humanoid, "fly")
            flyHumanoid = humanoid
            flyVelocity = Instance.new("BodyVelocity")
            flyVelocity.Name = "BrookhavenHubFly"
            flyVelocity.MaxForce = Vector3.new(1000000, 1000000, 1000000)
            flyVelocity.Parent = root
        end
        humanoid.PlatformStand = true
        local direction = humanoid.MoveDirection + Vector3.new(0, (up and 1 or 0) - (down and 1 or 0), 0)
        if direction.Magnitude > 1 then direction = direction.Unit end
        flyVelocity.Velocity = direction * values.fly
    elseif flyVelocity then stopFly() end
    local seat = humanoid and humanoid.SeatPart
    if flags.vehicle and activeVehicle and seat ~= activeVehicle then restoreVehicles() end
    if seat and seat:IsA("VehicleSeat") then
        if flags.vehicle then
            activeVehicle = seat
            if vehicleOriginals[seat] == nil then vehicleOriginals[seat] = seat.MaxSpeed end
            seat.MaxSpeed = values.vehicle
        end
        if flags.nitro and seat.ThrottleFloat > 0 then
            local velocity = seat.AssemblyLinearVelocity
            local forward = seat.CFrame.LookVector
            local flat = Vector3.new(forward.X, 0, forward.Z)
            if flat.Magnitude > 0 then
                flat = flat.Unit
                local speed = Vector3.new(velocity.X, 0, velocity.Z):Dot(flat)
                local increase = math.max(0, math.min(values.nitro - speed, 60 * math.min(dt, 0.1)))
                seat.AssemblyLinearVelocity = velocity + flat * increase
            end
        end
    end
    if flags.spectate then
        local targetHumanoid = selectedPlayer and selectedPlayer.Character and selectedPlayer.Character:FindFirstChildOfClass("Humanoid")
        if targetHumanoid and Workspace.CurrentCamera then Workspace.CurrentCamera.CameraSubject = targetHumanoid end
    end
end)
setLanguage("ru")
notify("Готово. Доступность функций зависит от игры.")
