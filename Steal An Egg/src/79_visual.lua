section("Visual effects")

do
    local correction, blur

    local function colorEffect()
        if correction then return correction end
        correction = Instance.new("ColorCorrectionEffect")
        correction.Name = "StealAnEggHubColor"
        correction.Parent = Lighting
        return correction
    end

    local function blurEffect()
        if blur then return blur end
        blur = Instance.new("BlurEffect")
        blur.Name = "StealAnEggHubBlur"
        blur.Parent = Lighting
        return blur
    end

    local function clearEffects()
        if correction then correction:Destroy(); correction = nil end
        if blur then blur:Destroy(); blur = nil end
    end

    local brightnessBox = inputBox("Effect brightness (-1 to 1)", "0")
    button("Set effect brightness", function()
        local n = extra.number(brightnessBox, -1, 1)
        if n then
            colorEffect().Brightness = n
            notify("Local effect brightness set")
        end
    end)

    local contrastBox = inputBox("Effect contrast (-1 to 1)", "0")
    button("Set effect contrast", function()
        local n = extra.number(contrastBox, -1, 1)
        if n then
            colorEffect().Contrast = n
            notify("Local effect contrast set")
        end
    end)

    local saturationBox = inputBox("Effect saturation (-1 to 1)", "0")
    button("Set effect saturation", function()
        local n = extra.number(saturationBox, -1, 1)
        if n then
            colorEffect().Saturation = n
            notify("Local effect saturation set")
        end
    end)

    local tintBox = inputBox("Tint RGB (0-255, 0-255, 0-255)", "255, 255, 255")
    button("Set effect tint", function()
        local r, g, b = tintBox.Text:match("^%s*([^,]+),%s*([^,]+),%s*([^,]+)%s*$")
        r, g, b = tonumber(r), tonumber(g), tonumber(b)
        if not r or not g or not b or r ~= r or g ~= g or b ~= b or r < 0 or g < 0 or b < 0 or r > 255 or g > 255 or b > 255 then
            notify("Enter RGB values between 0 and 255")
            return
        end
        colorEffect().TintColor = Color3.fromRGB(r, g, b)
        notify("Local effect tint set")
    end)

    local blurBox = inputBox("Blur amount (0-56)", "0")
    button("Set local blur", function()
        local n = extra.number(blurBox, 0, 56)
        if n then
            blurEffect().Size = n
            notify("Local blur set")
        end
    end)

    button("Reset color effect", function()
        if correction then correction:Destroy(); correction = nil end
        notify("Color effect removed")
    end)

    button("Reset blur", function()
        if blur then blur:Destroy(); blur = nil end
        notify("Blur removed")
    end)

    button("Reset all visual effects", function()
        clearEffects()
        notify("Visual effects removed")
    end)

    table.insert(extensionCleanups, clearEffects)
end
