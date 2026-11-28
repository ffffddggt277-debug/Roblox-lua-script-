section("Character protection")

do
    local sitHumanoid, sitOriginal
    local ragdollHumanoid, fallingOriginal, ragdollOriginal
    local velocityLimit = 150
    local velocityBox = inputBox("Anti-fling speed limit (50-500)", "150")

    local function restoreSit()
        if sitHumanoid and sitOriginal ~= nil then
            pcall(function() sitHumanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, sitOriginal) end)
        end
        sitHumanoid, sitOriginal = nil, nil
    end

    local function restoreRagdoll()
        if ragdollHumanoid then
            pcall(function()
                if fallingOriginal ~= nil then ragdollHumanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, fallingOriginal) end
                if ragdollOriginal ~= nil then ragdollHumanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, ragdollOriginal) end
            end)
        end
        ragdollHumanoid, fallingOriginal, ragdollOriginal = nil, nil, nil
    end

    toggle("Prevent sitting locally", "antiSit", function(enabled)
        if not enabled then restoreSit() end
    end)

    toggle("Prevent ragdoll locally", "antiRagdoll", function(enabled)
        if not enabled then restoreRagdoll() end
    end)

    button("Set anti-fling limit", function()
        local number = extra.number(velocityBox, 50, 500)
        if number then velocityLimit = number; notify("Anti-fling limit set") end
    end)

    toggle("Limit excessive character velocity", "antiFling", function() end)

    button("Restore character protections", function()
        if flags.antiSit then setters.antiSit(false) end
        if flags.antiRagdoll then setters.antiRagdoll(false) end
        if flags.antiFling then setters.antiFling(false) end
        notify("Character protections restored")
    end)

    connect(RunService.Heartbeat, function()
        local _, humanoid, root = characterParts()
        if flags.antiSit and humanoid ~= sitHumanoid then
            restoreSit()
            if humanoid then
                local ok, original = pcall(function() return humanoid:GetStateEnabled(Enum.HumanoidStateType.Seated) end)
                if ok then
                    sitHumanoid, sitOriginal = humanoid, original
                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
                    humanoid.Sit = false
                end
            end
        end
        if flags.antiRagdoll and humanoid ~= ragdollHumanoid then
            restoreRagdoll()
            if humanoid then
                local ok, falling, ragdoll = pcall(function()
                    return humanoid:GetStateEnabled(Enum.HumanoidStateType.FallingDown), humanoid:GetStateEnabled(Enum.HumanoidStateType.Ragdoll)
                end)
                if ok then
                    ragdollHumanoid, fallingOriginal, ragdollOriginal = humanoid, falling, ragdoll
                    humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                end
            end
        end
        if flags.antiFling and root and root.AssemblyLinearVelocity.Magnitude > velocityLimit then
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            root.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end
    end)

    connect(player.CharacterAdded, function()
        restoreSit()
        restoreRagdoll()
    end)
    table.insert(extensionCleanups, restoreSit)
    table.insert(extensionCleanups, restoreRagdoll)
end
