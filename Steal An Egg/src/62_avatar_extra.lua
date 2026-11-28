section("Avatar visibility")

do
    local active = {
        hideHead = false,
        hideArms = false,
        hideLegs = false,
        hideTorso = false,
        hideAccessories = false,
    }
    local groups = {
        hideHead = "hideHead",
        hideArms = "hideArms",
        hideLegs = "hideLegs",
        hideTorso = "hideTorso",
        hideAccessories = "hideAccessories",
    }
    local armNames = {
        ["Left Arm"] = true,
        ["Right Arm"] = true,
        LeftUpperArm = true,
        LeftLowerArm = true,
        LeftHand = true,
        RightUpperArm = true,
        RightLowerArm = true,
        RightHand = true,
    }
    local legNames = {
        ["Left Leg"] = true,
        ["Right Leg"] = true,
        LeftUpperLeg = true,
        LeftLowerLeg = true,
        LeftFoot = true,
        RightUpperLeg = true,
        RightLowerLeg = true,
        RightFoot = true,
    }
    local torsoNames = {
        Torso = true,
        UpperTorso = true,
        LowerTorso = true,
    }

    local function classify(part)
        local parent = part.Parent
        if parent and parent:IsA("Accessory") then return "hideAccessories" end
        if part.Name == "Head" then return "hideHead" end
        if armNames[part.Name] then return "hideArms" end
        if legNames[part.Name] then return "hideLegs" end
        if torsoNames[part.Name] then return "hideTorso" end
        return nil
    end

    local function updateCharacter()
        local character = player.Character
        if not character then return end
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then
                local category = classify(part)
                if category and active[category] then
                    extra.set(groups[category], part, "LocalTransparencyModifier", 1)
                end
            end
        end
    end

    local function configure(key, enabled)
        if enabled and flags.localInvisible then
            error("Disable full local avatar hiding first")
        end
        active[key] = enabled
        if enabled then
            updateCharacter()
        else
            extra.restore(groups[key])
        end
    end

    toggle("Hide head locally", "hideHead", function(enabled)
        configure("hideHead", enabled)
    end)

    toggle("Hide arms locally", "hideArms", function(enabled)
        configure("hideArms", enabled)
    end)

    toggle("Hide legs locally", "hideLegs", function(enabled)
        configure("hideLegs", enabled)
    end)

    toggle("Hide torso locally", "hideTorso", function(enabled)
        configure("hideTorso", enabled)
    end)

    toggle("Hide accessories locally", "hideAccessories", function(enabled)
        configure("hideAccessories", enabled)
    end)

    button("Restore local avatar visibility", function()
        if flags.localInvisible then setters.localInvisible(false) end
        for key in pairs(active) do
            if flags[key] then setters[key](false) end
        end
        notify("Local avatar visibility restored")
    end)

    local elapsed = 0
    connect(RunService.Heartbeat, function(dt)
        if not (active.hideHead or active.hideArms or active.hideLegs or active.hideTorso or active.hideAccessories) then return end
        elapsed = elapsed + dt
        if elapsed >= 0.25 then
            elapsed = 0
            updateCharacter()
        end
    end)

    connect(player.CharacterAdded, function()
        for _, group in pairs(groups) do extra.restore(group) end
    end)
end
