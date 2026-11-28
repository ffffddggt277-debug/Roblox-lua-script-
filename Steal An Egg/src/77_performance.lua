section("Performance")

do
    local watchers = {}

    local function setGroup(group, predicate, property, replacement, enabled)
        if watchers[group] then watchers[group]:Disconnect(); watchers[group] = nil end
        if not enabled then
            extra.restore(group)
            return
        end
        local function apply(object)
            if predicate(object) then extra.set(group, object, property, replacement) end
        end
        local ok, watcher = pcall(function() return Workspace.DescendantAdded:Connect(apply) end)
        if not ok then error("Could not monitor world effects") end
        watchers[group] = watcher
        for _, object in ipairs(Workspace:GetDescendants()) do apply(object) end
    end

    toggle("Hide local particles", "hideParticles", function(enabled)
        setGroup("performanceParticles", function(object)
            return object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam")
                or object:IsA("Smoke") or object:IsA("Fire") or object:IsA("Sparkles")
        end, "Enabled", false, enabled)
    end)

    toggle("Hide local decals", "hideDecals", function(enabled)
        setGroup("performanceDecals", function(object)
            return object:IsA("Decal") or object:IsA("Texture")
        end, "Transparency", 1, enabled)
    end)

    button("Restore performance settings", function()
        if flags.hideParticles then setters.hideParticles(false) end
        if flags.hideDecals then setters.hideDecals(false) end
        notify("Performance settings restored")
    end)

    table.insert(extensionCleanups, function()
        for _, watcher in pairs(watchers) do watcher:Disconnect() end
        table.clear(watchers)
        extra.restore("performanceParticles")
        extra.restore("performanceDecals")
    end)
end
