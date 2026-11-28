section("Lighting")

do
    local function editable()
        if flags.bright then notify("Disable fullbright before editing lighting"); return false end
        return true
    end

    local timeBox = inputBox("Local clock time (0-24)", "12")
    button("Set local time", function()
        if not editable() then return end
        local n = extra.number(timeBox, 0, 24)
        if n then extra.set("lightingTime", Lighting, "ClockTime", n); notify("Local time changed") end
    end)

    button("Restore local time", function()
        if not editable() then return end
        extra.restore("lightingTime")
        notify("Local time restored")
    end)

    local exposure = inputBox("Exposure (-5 to 5)", "0")
    button("Set local exposure", function()
        if not editable() then return end
        local n = extra.number(exposure, -5, 5)
        if n then extra.set("exposure", Lighting, "ExposureCompensation", n); notify("Exposure changed") end
    end)

    button("Restore exposure", function()
        if not editable() then return end
        extra.restore("exposure")
        notify("Exposure restored")
    end)

    local fog = inputBox("Fog end distance (0-100000)", "100000")
    button("Set fog distance", function()
        if not editable() then return end
        local n = extra.number(fog, 0, 100000)
        if n then extra.set("fog", Lighting, "FogEnd", n); notify("Fog distance changed locally") end
    end)

    button("Restore fog distance", function()
        if not editable() then return end
        extra.restore("fog")
        notify("Fog distance restored")
    end)

    toggle("Local shadows off", "noShadows", function(enabled)
        if not editable() then error("Disable fullbright before editing shadows") end
        if enabled then extra.set("shadows", Lighting, "GlobalShadows", false)
        else extra.restore("shadows") end
    end)

    local brightness = inputBox("Brightness (0-10)", "3")
    button("Set local brightness", function()
        if not editable() then return end
        local n = extra.number(brightness, 0, 10)
        if n then extra.set("brightness", Lighting, "Brightness", n); notify("Brightness changed locally") end
    end)

    button("Restore brightness", function()
        if not editable() then return end
        extra.restore("brightness")
        notify("Brightness restored")
    end)

    button("Restore lighting changes", function()
        if not editable() then return end
        for _, group in ipairs({"lightingTime", "exposure", "fog", "shadows", "brightness"}) do extra.restore(group) end
        if flags.noShadows then setters.noShadows(false) end
        notify("Lighting changes restored")
    end)
end
