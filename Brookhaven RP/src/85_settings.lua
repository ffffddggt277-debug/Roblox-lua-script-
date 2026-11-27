section("Settings")

do
    button("Русский язык", function()
        setLanguage("ru")
        notify("Русский язык выбран")
    end)

    button("English language", function()
        setLanguage("en")
        notify("English selected")
    end)

    button("Disable all active toggles", function()
        -- Fullbright must be disabled before individual lighting overrides.
        if flags.bright then setters.bright(false) end
        local keys = {}
        for key, enabled in pairs(flags) do
            if enabled and setters[key] then table.insert(keys, key) end
        end
        for _, key in ipairs(keys) do
            local ok = pcall(setters[key], false)
            if not ok then notify("Could not disable " .. key); return end
        end
        notify("All toggles disabled")
    end)

    button("Restore tracked properties", function()
        if flags.bright then setters.bright(false) end
        if flags.noShadows then setters.noShadows(false) end
        if flags.noAutoRotate then setters.noAutoRotate(false) end
        if flags.vehicleConfig then setters.vehicleConfig(false) end
        for _, key in ipairs({"hideHead", "hideArms", "hideLegs", "hideTorso", "hideAccessories"}) do
            if flags[key] then setters[key](false) end
        end
        extra.restoreAll()
        notify("Tracked properties restored")
    end)

    button("Clear session waypoints", function()
        table.clear(extra.waypoints)
        savedPosition = nil
        notify("Session waypoints cleared")
    end)
end
