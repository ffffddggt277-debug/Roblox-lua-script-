section("Movement +")

do
    local hip = inputBox("Hip height (-5 to 20)", "2")
    button("Set hip height", function()
        local humanoid = extra.humanoid()
        local n = extra.number(hip, -5, 20)
        if humanoid and n then
            extra.set("movement", humanoid, "HipHeight", n)
            notify("Hip height changed locally")
        end
    end)

    local slope = inputBox("Max slope angle (0-89)", "75")
    button("Set climbable slope", function()
        local humanoid = extra.humanoid()
        local n = extra.number(slope, 0, 89)
        if humanoid and n then
            extra.set("movement", humanoid, "MaxSlopeAngle", n)
            notify("Slope limit changed locally")
        end
    end)

    local gravity = inputBox("Local gravity (0-500)", "100")
    button("Set local gravity", function()
        local n = extra.number(gravity, 0, 500)
        if n then
            extra.set("gravity", Workspace, "Gravity", n)
            notify("Gravity changed locally")
        end
    end)

    button("Restore gravity", function()
        extra.restore("gravity")
        notify("Gravity restored")
    end)

    button("Restore movement properties", function()
        extra.restore("movement")
        notify("Movement properties restored")
    end)

    toggle("Disable auto rotation", "noAutoRotate", function(enabled)
        local humanoid = extra.humanoid()
        if enabled and not humanoid then
            error("Character is not ready")
        end
        if enabled then
            extra.set("autorotate", humanoid, "AutoRotate", false)
        else
            extra.restore("autorotate")
        end
    end)

    button("Sit down", function()
        local humanoid = extra.humanoid()
        if humanoid then
            humanoid.Sit = true
            notify("Sit requested")
        end
    end)

    button("Stand up", function()
        local humanoid = extra.humanoid()
        if humanoid then
            if flags.fly then setters.fly(false) end
            humanoid.Sit = false
            humanoid.PlatformStand = false
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            notify("Stand requested")
        end
    end)

    button("Jump once", function()
        local humanoid = extra.humanoid()
        if humanoid then
            humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            notify("Jump requested")
        end
    end)

    button("Reset character", function()
        local humanoid = extra.humanoid()
        if humanoid then
            humanoid.Health = 0
            notify("Character reset requested")
        end
    end)

    button("Stop character velocity", function()
        local root = extra.root()
        if root then
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            notify("Velocity cleared locally")
        end
    end)

    button("Stop character spin", function()
        local root = extra.root()
        if root then
            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            notify("Spin cleared locally")
        end
    end)

    button("Dash forward", function()
        local root = extra.root()
        if root then
            root.AssemblyLinearVelocity = root.AssemblyLinearVelocity + root.CFrame.LookVector * 60
            notify("Dash requested")
        end
    end)

    button("Teleport 5 studs up", function()
        local root = extra.root()
        if root then
            teleport(root.CFrame + Vector3.new(0, 5, 0))
        end
    end)

    button("Teleport 5 studs down", function()
        local root = extra.root()
        if root then
            teleport(root.CFrame + Vector3.new(0, -5, 0))
        end
    end)

    connect(player.CharacterAdded, function()
        extra.restore("movement")
        extra.restore("autorotate")
        if flags.noAutoRotate and setters.noAutoRotate then
            setters.noAutoRotate(false)
        end
    end)
end
