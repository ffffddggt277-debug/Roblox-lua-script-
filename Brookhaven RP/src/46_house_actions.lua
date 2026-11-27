section("House actions")

do
    local function request(action, argument)
        if game.PlaceId ~= 4924922222 then
            notify("House actions are available only in Brookhaven RP")
            return
        end
        local storage = game:GetService("ReplicatedStorage")
        local folder = storage:FindFirstChild("RE")
        local remote = folder and folder:FindFirstChild("1Player1sHous1e")
        if not remote or not remote:IsA("RemoteEvent") then
            notify("House controls are unavailable in this game version")
            return
        end
        local ok = pcall(function()
            if argument == nil then remote:FireServer(action) else remote:FireServer(action, argument) end
        end)
        notify(ok and "Request sent to server; check your house" or "House request failed")
    end

    button("Toggle your house garage (request)", function()
        request("GarageDoor")
    end)

    button("Toggle your house curtains (request)", function()
        request("Curtains")
    end)

    local color = inputBox("House color RGB (0-255)", "255, 255, 255")
    button("Set your house color (request)", function()
        local r, g, b = color.Text:match("^%s*([^,]+),%s*([^,]+),%s*([^,]+)%s*$")
        r, g, b = tonumber(r), tonumber(g), tonumber(b)
        if not r or not g or not b or r ~= r or g ~= g or b ~= b or r < 0 or g < 0 or b < 0 or r > 255 or g > 255 or b > 255 then
            notify("Enter RGB values between 0 and 255")
            return
        end
        request("ColorPickHouse", Color3.fromRGB(r, g, b))
    end)

    local music = inputBox("House music asset ID")
    button("Play house music (request)", function()
        local id = music.Text:match("^%s*(%d+)%s*$")
        if not id or #id > 20 then notify("Enter a numeric audio asset ID"); return end
        request("PickHouseMusicText", id)
    end)

    button("Stop house music (request)", function()
        request("PickingHouseMusicStop", "")
    end)
end
