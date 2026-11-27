section("Tools and music")

do
    local toolBox = inputBox("Existing tool name")
    local function findTool(name)
        local backpack = player:FindFirstChildOfClass("Backpack")
        local character = player.Character
        local needle = name:match("^%s*(.-)%s*$"):lower()
        if needle == "" then return nil end
        for _, container in ipairs({backpack, character}) do
            if container then
                for _, tool in ipairs(container:GetChildren()) do
                    if tool:IsA("Tool") and tool.Name:lower() == needle then return tool end
                end
            end
        end
        return nil
    end

    button("Equip named owned tool", function()
        local tool = findTool(toolBox.Text)
        local humanoid = extra.humanoid()
        if humanoid and tool then
            humanoid:EquipTool(tool)
            notify("Equipped " .. tool.Name)
        elseif humanoid then
            notify("Tool not found in character or backpack")
        end
    end)

    button("Unequip current tools", function()
        local humanoid = extra.humanoid()
        if humanoid then humanoid:UnequipTools(); notify("Tools unequipped") end
    end)

    button("List owned tools", function()
        local names = {}
        local backpack = player:FindFirstChildOfClass("Backpack")
        for _, container in ipairs({backpack, player.Character}) do
            if container then
                for _, tool in ipairs(container:GetChildren()) do
                    if tool:IsA("Tool") then table.insert(names, tool.Name) end
                end
            end
        end
        table.sort(names)
        notify(#names > 0 and table.concat(names, ", ") or "No tools found")
    end)

    local pending = false
    local function requestTool(name)
        if pending then notify("A tool request is already pending"); return end
        if game.PlaceId ~= 4924922222 then notify("Tool request is available only in Brookhaven RP"); return end
        local storage = game:GetService("ReplicatedStorage")
        local folder = storage:FindFirstChild("RE")
        local remote = folder and folder:FindFirstChild("1Too1l")
        if not remote or not remote:IsA("RemoteFunction") then
            notify("Brookhaven tool remote not available")
            return
        end
        if name == "" or #name > 60 then notify("Enter a valid tool name"); return end
        pending = true
        notify("Requesting tool; server may reject it")
        task.spawn(function()
            local ok = pcall(function() remote:InvokeServer("PickingTools", name) end)
            task.wait(1)
            pending = false
            if not alive then return end
            if not ok then
                notify("Tool request failed")
            elseif findTool(name) then
                notify("Tool received: " .. name)
            else
                notify("Tool not received; request may be unsupported")
            end
        end)
    end

    button("Request named Brookhaven tool", function()
        requestTool(toolBox.Text:match("^%s*(.-)%s*$"))
    end)

    button("Request boombox (experimental)", function()
        requestTool("Boombox")
    end)

    local audioId = inputBox("Local audio asset ID")
    local volume = inputBox("Local audio volume (0-10)", "1")
    local sound
    local function getSound()
        if not sound then
            sound = Instance.new("Sound")
            sound.Name = "BrookhavenHubLocalAudio"
            sound.Parent = gui
        end
        return sound
    end

    button("Play local audio", function()
        local id = audioId.Text:match("^%s*(%d+)%s*$")
        local n = extra.number(volume, 0, 10)
        if not id or #id > 20 then notify("Enter a numeric audio asset ID"); return end
        if not n then return end
        local audio = getSound()
        audio.SoundId = "rbxassetid://" .. id
        audio.Volume = n
        audio:Play()
        notify("Local playback requested; audio permissions apply")
    end)

    button("Pause local audio", function()
        if sound then sound:Pause(); notify("Audio paused") else notify("No local audio") end
    end)

    button("Resume local audio", function()
        if sound then sound:Resume(); notify("Audio resumed") else notify("No local audio") end
    end)

    button("Stop local audio", function()
        if sound then sound:Stop(); notify("Audio stopped") else notify("No local audio") end
    end)

    button("Set local audio volume", function()
        local n = extra.number(volume, 0, 10)
        if n and sound then sound.Volume = n; notify("Audio volume set")
        elseif n then notify("Play local audio first") end
    end)

    toggle("Loop local audio", "audioLoop", function(enabled)
        getSound().Looped = enabled
    end)

    button("Rewind local audio", function()
        if sound then sound.TimePosition = 0; notify("Audio rewound") else notify("No local audio") end
    end)

    table.insert(extensionCleanups, function()
        if sound then sound:Stop(); sound:Destroy(); sound = nil end
    end)
end
