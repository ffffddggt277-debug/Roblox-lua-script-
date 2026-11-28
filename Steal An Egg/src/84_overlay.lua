section("Overlay")

do
    local crosshair, hud
    local elapsed, frameCount = 0, 0
    local showPosition, showFps, showSpeed = true, true, true

    local function destroyCrosshair()
        if crosshair then crosshair:Destroy(); crosshair = nil end
    end

    local function destroyHud()
        if hud then hud:Destroy(); hud = nil end
        elapsed, frameCount = 0, 0
    end

    local function makeCrosshair()
        if crosshair then return crosshair end
        crosshair = make("TextLabel", {
            Name = "StealAnEggHubCrosshair",
            Position = UDim2.new(0.5, -12, 0.5, -12),
            Size = UDim2.new(0, 24, 0, 24),
            BackgroundTransparency = 1,
            Text = "+",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextStrokeTransparency = 0,
            TextSize = 24,
            ZIndex = 20,
            Font = Enum.Font.GothamBold,
        }, gui)
        return crosshair
    end

    local function makeHud()
        if hud then return hud end
        hud = make("TextLabel", {
            Name = "StealAnEggHubStats",
            Position = UDim2.new(0, 8, 0, 8),
            Size = UDim2.new(0, 210, 0, 65),
            BackgroundColor3 = Color3.fromRGB(23, 26, 36),
            BackgroundTransparency = 0.2,
            Text = "Waiting for character",
            TextColor3 = Color3.fromRGB(255, 255, 255),
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 20,
            Font = Enum.Font.Gotham,
        }, gui)
        make("UICorner", {CornerRadius = UDim.new(0, 6)}, hud)
        return hud
    end

    toggle("Show crosshair", "crosshair", function(enabled)
        if enabled then makeCrosshair() else destroyCrosshair() end
    end)

    button("Crosshair: plus", function()
        makeCrosshair().Text = "+"
        if not flags.crosshair then setters.crosshair(true) end
        notify("Crosshair style set")
    end)

    button("Crosshair: dot", function()
        makeCrosshair().Text = "•"
        if not flags.crosshair then setters.crosshair(true) end
        notify("Crosshair style set")
    end)

    toggle("Show stats overlay", "statsHud", function(enabled)
        if enabled then makeHud() else destroyHud() end
    end)

    toggle("Stats: show coordinates", "hudPosition", function(enabled)
        showPosition = enabled
    end)

    toggle("Stats: show FPS", "hudFps", function(enabled)
        showFps = enabled
    end)

    toggle("Stats: show speed", "hudSpeed", function(enabled)
        showSpeed = enabled
    end)

    -- Match the visible initial ON state of the statistics filters.
    setters.hudPosition(true)
    setters.hudFps(true)
    setters.hudSpeed(true)

    connect(RunService.Heartbeat, function(dt)
        if not flags.statsHud or not hud or dt <= 0 then return end
        elapsed = elapsed + dt
        frameCount = frameCount + 1
        if elapsed < 0.5 then return end
        local lines = {}
        local _, _, root = characterParts()
        if showFps then table.insert(lines, string.format("FPS: %.0f", frameCount / elapsed)) end
        if showPosition and root then
            local p = root.Position
            table.insert(lines, string.format("XYZ: %.0f, %.0f, %.0f", p.X, p.Y, p.Z))
        end
        if showSpeed and root then
            table.insert(lines, string.format("Speed: %.1f", root.AssemblyLinearVelocity.Magnitude))
        end
        hud.Text = #lines > 0 and table.concat(lines, "\n") or "Stats filters are off"
        elapsed, frameCount = 0, 0
    end)

    table.insert(extensionCleanups, function()
        destroyCrosshair()
        destroyHud()
    end)
end
