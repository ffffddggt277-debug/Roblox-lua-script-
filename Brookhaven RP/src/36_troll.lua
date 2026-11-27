section("Troll")

do
    local targetBox = inputBox("Troll target username")
    local radiusBox = inputBox("Orbit radius (3-15)", "6")
    local selected, origin
    local elapsed, angle, radius = 0, 0, 6

    local function resolveTarget()
        local target = findPlayer(targetBox.Text)
        if not target then
            notify("Enter a unique target username")
            return nil
        end
        return target
    end

    local function targetRoot(target)
        return target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    end

    local function begin(key, otherKey)
        local target = resolveTarget()
        local root = extra.root()
        if not target or not root or not targetRoot(target) then
            error("Target or character is not ready")
        end
        local newRadius = radius
        if key == "trollOrbit" then
            newRadius = extra.number(radiusBox, 3, 15)
            if not newRadius then error("Invalid orbit radius") end
        end
        local previousOrigin = flags[otherKey] and origin or nil
        if flags[otherKey] then setters[otherKey](false) end
        selected = target
        origin = previousOrigin or root.CFrame
        lastTeleport = origin
        radius, elapsed, angle = newRadius, 0, 0
    end

    local function finish()
        selected = nil
        elapsed = 0
    end

    toggle("Follow target", "trollFollow", function(enabled)
        if enabled then begin("trollFollow", "trollOrbit") else finish() end
    end)

    toggle("Orbit target", "trollOrbit", function(enabled)
        if enabled then begin("trollOrbit", "trollFollow") else finish() end
    end)

    local function moveNear(x, y, z, jump)
        local target = resolveTarget()
        local targetPart = targetRoot(target)
        if not targetPart then notify("Target character is not ready"); return false end
        local _, _, root = characterParts()
        if not root then notify("Character is not ready"); return false end
        teleport(targetPart.CFrame * CFrame.new(x, y, z))
        if jump then
            local _, humanoid = characterParts()
            if humanoid then humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end
        end
        return true
    end

    button("Appear behind target", function() moveNear(0, 0, 4, false) end)
    button("Appear in front of target", function() moveNear(0, 0, -4, false) end)
    button("Appear left of target", function() moveNear(-4, 0, 0, false) end)
    button("Appear right of target", function() moveNear(4, 0, 0, false) end)
    button("Jump beside target", function() moveNear(4, 0, 0, true) end)
    button("Appear above target", function() moveNear(0, 6, 0, false) end)
    button("Sit beside target", function()
        if moveNear(4, 0, 0, false) then
            local _, humanoid = characterParts()
            if humanoid then humanoid.Sit = true end
        end
    end)
    button("Spin your character", function()
        local root = extra.root()
        if root then
            local ok = extra.set("trollSpin", root, "AssemblyAngularVelocity", Vector3.new(0, 12, 0))
            notify(ok and "Character spin requested" or "Character spin unavailable")
        end
    end)
    button("Stop troll spin", function()
        local root = extra.root()
        if root then
            extra.restore("trollSpin")
            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
            notify("Character spin stopped")
        end
    end)

    button("Bump target (physics request)", function()
        local target = resolveTarget()
        local targetPart = targetRoot(target)
        local root = extra.root()
        if not root or not targetPart then notify("Target character is not ready"); return end
        teleport(targetPart.CFrame * CFrame.new(0, 0, 3))
        root.AssemblyLinearVelocity = targetPart.CFrame.LookVector * 60 + Vector3.new(0, 5, 0)
        notify("Bump requested; physics depends on the server")
    end)

    button("Stop troll movement and return", function()
        if flags.trollFollow then setters.trollFollow(false) end
        if flags.trollOrbit then setters.trollOrbit(false) end
        if origin then teleport(origin); origin = nil else notify("No troll start position saved") end
    end)

    connect(RunService.Heartbeat, function(dt)
        if not selected or not (flags.trollFollow or flags.trollOrbit) then return end
        elapsed = elapsed + dt
        if elapsed < 0.4 then return end
        local step = elapsed
        elapsed = 0
        local character, _, root = characterParts()
        local other = targetRoot(selected)
        if not character or not root or not other then return end
        if flags.trollFollow then
            if (root.Position - other.Position).Magnitude > 4 then
                character:PivotTo(other.CFrame * CFrame.new(0, 0, 4))
            end
        else
            angle = (angle + step * 1.5) % (math.pi * 2)
            character:PivotTo(other.CFrame * CFrame.new(math.cos(angle) * radius, 0, math.sin(angle) * radius))
        end
    end)

    connect(Players.PlayerRemoving, function(target)
        if target ~= selected then return end
        if flags.trollFollow then setters.trollFollow(false) end
        if flags.trollOrbit then setters.trollOrbit(false) end
        notify("Target left; troll movement stopped")
    end)

    connect(player.CharacterAdded, function()
        extra.restore("trollSpin")
        if flags.trollFollow then setters.trollFollow(false) end
        if flags.trollOrbit then setters.trollOrbit(false) end
        origin = nil
    end)
end
