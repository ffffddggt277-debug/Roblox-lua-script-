section("Player tools")
extra.playerQuery = playerBox

do
    local function targetRoot()
        local target = extra.target()
        local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if target and not root then notify("Target character is not ready") end
        return target, root
    end

    button("Select nearest player", function()
        local root = extra.root()
        if not root then return end
        local nearest, distance
        for _, target in ipairs(Players:GetPlayers()) do
            local otherRoot = target ~= player and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            if otherRoot then
                local d = (otherRoot.Position - root.Position).Magnitude
                if not distance or d < distance then nearest, distance = target, d end
            end
        end
        if nearest then
            playerBox.Text = nearest.Name
            notify("Selected " .. nearest.Name)
        else
            notify("No other loaded player found")
        end
    end)

    button("Copy selected username", function()
        local target = extra.target()
        if target then extra.copy(target.Name) end
    end)

    button("Copy selected display name", function()
        local target = extra.target()
        if target then extra.copy(target.DisplayName) end
    end)

    button("Copy selected user ID", function()
        local target = extra.target()
        if target then extra.copy(target.UserId) end
    end)

    button("Show selected player details", function()
        local target = extra.target()
        if target then
            notify(target.Name .. " | ID " .. tostring(target.UserId) .. " | account " .. tostring(target.AccountAge) .. " days")
        end
    end)

    button("Show distance to player", function()
        local _, otherRoot = targetRoot()
        local root = extra.root()
        if root and otherRoot then
            notify(string.format("Distance: %.1f studs", (otherRoot.Position - root.Position).Magnitude))
        end
    end)

    button("Show selected player health", function()
        local target = extra.target()
        local humanoid = target and target.Character and target.Character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            notify(string.format("Health: %.0f / %.0f", humanoid.Health, humanoid.MaxHealth))
        elseif target then
            notify("Target character is not ready")
        end
    end)

    button("Teleport above player", function()
        local _, otherRoot = targetRoot()
        if otherRoot then teleport(otherRoot.CFrame * CFrame.new(0, 6, 0)) end
    end)

    button("Teleport in front of player", function()
        local _, otherRoot = targetRoot()
        if otherRoot then teleport(otherRoot.CFrame * CFrame.new(0, 0, -5)) end
    end)

    button("Spectate selected player", function()
        if flags.spectate then setters.spectate(false) end
        setters.spectate(true)
    end)

    button("Return camera to self", function()
        if flags.spectate then
            setters.spectate(false)
        else
            resetCamera()
            notify("Camera returned to your character")
        end
    end)

    local labels, labelConnections, playerConnections, pendingConnections = {}, {}, {}, {}
    local function clearLabels()
        disconnectAll(labelConnections)
        for _, label in pairs(labels) do label:Destroy() end
        table.clear(labels)
        table.clear(playerConnections)
        table.clear(pendingConnections)
    end

    local function attach(target, character)
        if labels[target] then labels[target]:Destroy(); labels[target] = nil end
        if not flags.nameEsp or not character then return end
        if pendingConnections[target] then pendingConnections[target]:Disconnect(); pendingConnections[target] = nil end
        local head = character:FindFirstChild("Head") or character:FindFirstChild("HumanoidRootPart")
        if not head then
            pendingConnections[target] = connect(character.ChildAdded, function(child)
                if child.Name == "Head" or child.Name == "HumanoidRootPart" then
                    if target.Character == character then attach(target, character) end
                end
            end, labelConnections)
            return
        end
        local billboard = make("BillboardGui", {
            Name = "StealAnEggNameESP", Adornee = head, AlwaysOnTop = true,
            Size = UDim2.new(0, 180, 0, 36), ExtentsOffset = Vector3.new(0, 3, 0),
        }, gui)
        make("TextLabel", {
            Name = "Info", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
            Text = target.DisplayName, TextColor3 = Color3.fromRGB(255, 255, 255),
            TextStrokeTransparency = 0, TextSize = 14, Font = Enum.Font.GothamBold,
        }, billboard)
        labels[target] = billboard
    end

    local function watch(target)
        if target == player then return end
        playerConnections[target] = connect(target.CharacterAdded, function(character) attach(target, character) end, labelConnections)
        attach(target, target.Character)
    end

    toggle("Player names and distance", "nameEsp", function(enabled)
        clearLabels()
        if not enabled then return end
        for _, target in ipairs(Players:GetPlayers()) do watch(target) end
        connect(Players.PlayerAdded, watch, labelConnections)
        connect(Players.PlayerRemoving, function(target)
            if playerConnections[target] then playerConnections[target]:Disconnect(); playerConnections[target] = nil end
            if pendingConnections[target] then pendingConnections[target]:Disconnect(); pendingConnections[target] = nil end
            if labels[target] then labels[target]:Destroy(); labels[target] = nil end
        end, labelConnections)
    end)

    local elapsed = 0
    connect(RunService.Heartbeat, function(dt)
        if not flags.nameEsp then return end
        elapsed = elapsed + dt
        if elapsed < 0.25 then return end
        elapsed = 0
        local _, _, root = characterParts()
        for target, label in pairs(labels) do
            local otherRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            local info = label:FindFirstChild("Info")
            if info then
                local suffix = root and otherRoot and string.format(" | %.0f studs", (otherRoot.Position - root.Position).Magnitude) or ""
                info.Text = target.DisplayName .. suffix
            end
        end
    end)
    table.insert(extensionCleanups, clearLabels)
end
