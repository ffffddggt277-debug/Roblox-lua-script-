-- Steal An Egg Hub: client-side utilities for executor environments.
-- No external scripts are downloaded or executed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer

if not player then error("Steal An Egg Hub must run on a client") end
local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.StealAnEggHubUnload) == "function" then
    pcall(env.StealAnEggHubUnload)
end

local connections, espConnections, espPlayerConnections, highlights = {}, {}, {}, {}
local extensionCleanups = {}
local translations, language, captions = {}, "en", {}
local updateBreadcrumb
local function localize(text)
    return language == "ru" and (translations[text] or text) or text
end
local function refreshCaption(binding)
    local text = localize(binding.source)
    if binding.suffix then text = text .. binding.suffix() end
    binding.object[binding.property] = text
end
local function bindCaption(object, property, source, suffix)
    local binding = {object = object, property = property, source = source, suffix = suffix}
    table.insert(captions, binding)
    refreshCaption(binding)
    return binding
end
local function setLanguage(value)
    language = value
    for _, binding in ipairs(captions) do refreshCaption(binding) end
    if updateBreadcrumb then updateBreadcrumb() end
end
local flags = {speed = false, jump = false, fly = false, noclip = false, infiniteJump = false, esp = false, bright = false, antiAfk = false, spectate = false, localInvisible = false}
local values = {speed = 32, jump = 75, fly = 50}
local savedPosition, lastTeleport, selectedPlayer, flyVelocity, flyHumanoid
local travelHistory = {points = {}, index = 0}
local humanoidOriginals, collisionOriginals, transparencyOriginals = {}, {}, {}
local lightOriginals
local up, down = false, false
local alive = true
local gui, status, eventFeed

local function connect(signal, fn, collection)
    local connection = signal:Connect(fn)
    table.insert(collection or connections, connection)
    return connection
end
local function disconnectAll(list)
    for _, connection in ipairs(list) do connection:Disconnect() end
    table.clear(list)
end
local function notify(message)
    message = localize(message)
    if status then status.Text = message end
    if eventFeed then eventFeed(message) end
end
local function characterParts()
    local character = player.Character
    if not character then return end
    return character, character:FindFirstChildOfClass("Humanoid"), character:FindFirstChild("HumanoidRootPart")
end
local function rememberHumanoid(humanoid, field)
    if not humanoid then return end
    local originals = humanoidOriginals[humanoid]
    if not originals then originals = {}; humanoidOriginals[humanoid] = originals end
    if field == "speed" and originals.speed == nil then
        originals.speed = humanoid.WalkSpeed
    elseif field == "jump" and originals.jump == nil then
        originals.jump = {power = humanoid.JumpPower, usePower = humanoid.UseJumpPower}
    elseif field == "fly" and originals.fly == nil then
        originals.fly = humanoid.PlatformStand
    end
end
local function restoreMovement(field)
    for humanoid, original in pairs(humanoidOriginals) do
        pcall(function()
            if (field == "speed" or field == "all") and original.speed ~= nil then
                humanoid.WalkSpeed = original.speed
                original.speed = nil
            end
            if (field == "jump" or field == "all") and original.jump ~= nil then
                humanoid.JumpPower = original.jump.power
                humanoid.UseJumpPower = original.jump.usePower
                original.jump = nil
            end
        end)
    end
end
local function stopFly()
    if flyVelocity then flyVelocity:Destroy(); flyVelocity = nil end
    if flyHumanoid then
        local original = humanoidOriginals[flyHumanoid]
        if original and original.fly ~= nil then
            pcall(function() flyHumanoid.PlatformStand = original.fly end)
            original.fly = nil
        end
        flyHumanoid = nil
    end
    up, down = false, false
end
local function restoreCollisions()
    for part, original in pairs(collisionOriginals) do
        pcall(function() part.CanCollide = original end)
    end
    table.clear(collisionOriginals)
end
local function clearEsp()
    disconnectAll(espConnections)
    for _, highlight in pairs(highlights) do highlight:Destroy() end
    table.clear(highlights)
    table.clear(espPlayerConnections)
end
local function addEsp(target)
    if target == player then return end
    local function attach(character)
        if highlights[target] then highlights[target]:Destroy(); highlights[target] = nil end
        if not flags.esp or not character then return end
        local highlight = Instance.new("Highlight")
        highlight.Name = "StealAnEggHubHighlight"
        highlight.FillColor = Color3.fromRGB(62, 195, 255)
        highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
        highlight.FillTransparency = 0.55
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Adornee = character
        highlight.Parent = gui
        highlights[target] = highlight
    end
    espPlayerConnections[target] = connect(target.CharacterAdded, attach, espConnections)
    attach(target.Character)
end
local function setEsp(enabled)
    clearEsp()
    if not enabled then return end
    for _, target in ipairs(Players:GetPlayers()) do addEsp(target) end
    connect(Players.PlayerAdded, addEsp, espConnections)
    connect(Players.PlayerRemoving, function(target)
        if espPlayerConnections[target] then espPlayerConnections[target]:Disconnect(); espPlayerConnections[target] = nil end
        if highlights[target] then highlights[target]:Destroy(); highlights[target] = nil end
    end, espConnections)
end
local function setBright(enabled)
    if enabled then
        lightOriginals = {brightness = Lighting.Brightness, clockTime = Lighting.ClockTime, fogEnd = Lighting.FogEnd, globalShadows = Lighting.GlobalShadows, ambient = Lighting.Ambient}
        Lighting.Brightness = 3
        Lighting.ClockTime = 14
        Lighting.FogEnd = 100000
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(180, 180, 180)
    elseif lightOriginals then
        Lighting.Brightness = lightOriginals.brightness
        Lighting.ClockTime = lightOriginals.clockTime
        Lighting.FogEnd = lightOriginals.fogEnd
        Lighting.GlobalShadows = lightOriginals.globalShadows
        Lighting.Ambient = lightOriginals.ambient
        lightOriginals = nil
    end
end
local function restoreProperties(records, property)
    for instance, original in pairs(records) do
        pcall(function() instance[property] = original end)
    end
    table.clear(records)
end
local function restoreVisibility() restoreProperties(transparencyOriginals, "LocalTransparencyModifier") end
local function resetCamera()
    local _, humanoid = characterParts()
    if Workspace.CurrentCamera and humanoid then Workspace.CurrentCamera.CameraSubject = humanoid end
end
local function unload()
    if not alive then return end
    alive = false
    setBright(false)
    for i = #extensionCleanups, 1, -1 do pcall(extensionCleanups[i]) end
    flags.fly = false
    stopFly()
    restoreMovement("all")
    restoreCollisions()
    restoreVisibility()
    clearEsp()
    if flags.spectate then resetCamera() end
    disconnectAll(connections)
    if gui then gui:Destroy() end
    if env.StealAnEggHubUnload == unload then env.StealAnEggHubUnload = nil end
end
env.StealAnEggHubUnload = unload

-- PlayerGui also works without access to protected CoreGui.
local playerGui = player:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("StealAnEggHub")
if oldGui then oldGui:Destroy() end
gui = Instance.new("ScreenGui")
gui.Name = "StealAnEggHub"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local function make(class, props, parent)
    local instance = Instance.new(class)
    for key, value in pairs(props) do instance[key] = value end
    instance.Parent = parent
    return instance
end
local panel = make("Frame", {Name = "Panel", Size = UDim2.new(0.9, 0, 0.85, 0), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(14, 18, 30), BorderSizePixel = 0}, gui)
make("UISizeConstraint", {MaxSize = Vector2.new(560, 600)}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, panel)
make("UIStroke", {Color = Color3.fromRGB(80, 105, 142), Thickness = 1.2}, panel)
local header = make("TextLabel", {Name = "Header", Size = UDim2.new(1, 0, 0, 48), BackgroundColor3 = Color3.fromRGB(24, 32, 51), Text = "", TextColor3 = Color3.new(1, 1, 1), TextSize = 18, Font = Enum.Font.GothamBold, Active = true}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 12)}, header)
make("TextLabel", {Name = "BrandTitle", Size = UDim2.new(1, -170, 0, 25), Position = UDim2.new(0, 12, 0, 5), BackgroundTransparency = 1, Text = "STEAL AN EGG", TextColor3 = Color3.fromRGB(247, 244, 255), TextSize = 16, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBold}, header)
local brandSubtitle = make("TextLabel", {Name = "BrandSubtitle", Size = UDim2.new(1, -170, 0, 15), Position = UDim2.new(0, 12, 0, 29), BackgroundTransparency = 1, Text = "EGGS  /  CONTROL CENTER", TextColor3 = Color3.fromRGB(166, 154, 200), TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham}, header)
local close = make("TextButton", {Size = UDim2.new(0, 36, 0, 34), Position = UDim2.new(1, -40, 0, 7), BackgroundColor3 = Color3.fromRGB(130, 52, 58), Text = "X", TextColor3 = Color3.new(1, 1, 1), TextSize = 18}, header)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, close)
status = make("TextLabel", {Name = "Status", Size = UDim2.new(1, -16, 0, 32), Position = UDim2.new(0, 8, 1, -36), BackgroundColor3 = Color3.fromRGB(25, 36, 53), BackgroundTransparency = 0.05, Text = "Ready", TextColor3 = Color3.fromRGB(194, 224, 255), TextSize = 13, TextWrapped = true, Font = Enum.Font.Gotham}, panel)
make("UICorner", {CornerRadius = UDim.new(0, 7)}, status)
local groupsBar = make("ScrollingFrame", {Name = "Groups", Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 0, 53), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0), ScrollingDirection = Enum.ScrollingDirection.X}, panel)
local groupsLayout = make("UIListLayout", {Padding = UDim.new(0, 5), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, groupsBar)
connect(groupsLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function() groupsBar.CanvasSize = UDim2.new(0, groupsLayout.AbsoluteContentSize.X + 8, 0, 0) end)
local tabs = make("ScrollingFrame", {Name = "Sections", Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0, 8, 0, 88), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(0, 0, 0, 0), ScrollingDirection = Enum.ScrollingDirection.X}, panel)
local tabLayout = make("UIListLayout", {Padding = UDim.new(0, 5), FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder}, tabs)
connect(tabLayout:GetPropertyChangedSignal("AbsoluteContentSize"), function() tabs.CanvasSize = UDim2.new(0, tabLayout.AbsoluteContentSize.X + 8, 0, 0) end)
local minimize = make("TextButton", {Size = UDim2.new(0, 36, 0, 34), Position = UDim2.new(1, -80, 0, 7), BackgroundColor3 = Color3.fromRGB(65, 78, 99), Text = "–", TextColor3 = Color3.new(1, 1, 1), TextSize = 20}, header)
make("UICorner", {CornerRadius = UDim.new(0, 6)}, minimize)
local openSearch, openFavorites, refreshFavorites
local searchShortcut = make("TextButton", {Name = "SearchShortcut", Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -120, 0, 7), BackgroundColor3 = Color3.fromRGB(53, 48, 76), Text = "?", TextColor3 = Color3.new(1, 1, 1), TextSize = 20, Font = Enum.Font.GothamBold}, header)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, searchShortcut)
local favoritesShortcut = make("TextButton", {Name = "FavoritesShortcut", Size = UDim2.new(0, 34, 0, 34), Position = UDim2.new(1, -160, 0, 7), BackgroundColor3 = Color3.fromRGB(53, 48, 76), Text = "★", TextColor3 = Color3.fromRGB(244, 210, 116), TextSize = 18, Font = Enum.Font.GothamBold}, header)
make("UICorner", {CornerRadius = UDim.new(0, 8)}, favoritesShortcut)
connect(searchShortcut.MouseButton1Click, function() if openSearch then openSearch() end end)
connect(favoritesShortcut.MouseButton1Click, function() if openFavorites then openFavorites() end end)
local favorites = {}
local pages, tabButtons, scroll = {}, {}, nil
local groups, pageGroups, activeGroup = {}, {}, nil
local minimized, activePage = false, nil
local function toggleMinimized()
    minimized = not minimized
    panel.Size = minimized and UDim2.new(0.9, 0, 0, 48) or UDim2.new(0.9, 0, 0.85, 0)
    tabs.Visible = not minimized
    groupsBar.Visible = not minimized
    status.Visible = not minimized
    for _, page in ipairs(pages) do page.Visible = not minimized and page == activePage end
    minimize.Text = minimized and "+" or "–"
end
connect(minimize.MouseButton1Click, toggleMinimized)
connect(UserInputService.InputBegan, function(input, processed)
    if not processed and not UserInputService:GetFocusedTextBox() and input.KeyCode == Enum.KeyCode.RightShift then
        toggleMinimized()
    end
end)
connect(close.MouseButton1Click, unload)

-- Drag with mouse or touch.
local dragging, dragInput, dragStart, startPosition, activeDragInput
connect(header.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging, dragStart, startPosition, activeDragInput = true, input.Position, panel.Position, input
    end
end)
connect(header.InputChanged, function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
end)
connect(UserInputService.InputEnded, function(input) if input == activeDragInput then dragging = false; activeDragInput = nil end end)
connect(UserInputService.InputChanged, function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        local camera = Workspace.CurrentCamera
        local view, size = camera and camera.ViewportSize, panel.AbsoluteSize
        if view and size and view.X > 0 and view.Y > 0 then
            -- Keep the header reachable even if dragged to the edge on a phone.
            local x = startPosition.X.Scale * view.X + startPosition.X.Offset + delta.X
            local y = startPosition.Y.Scale * view.Y + startPosition.Y.Offset + delta.Y
            x = math.max(48 - size.X / 2, math.min(view.X + size.X / 2 - 48, x))
            y = math.max(size.Y / 2, math.min(view.Y + size.Y / 2 - 48, y))
            panel.Position = UDim2.new(0, x, 0, y)
        else
            panel.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
        end
    end
end)
local order, tabOrder = 0, 0
local actionIndex, activeSection = {}, nil
local categoryFor = {
    ["Eggs"] = "Eggs", ["Egg tools"] = "Eggs", ["Own eggs"] = "Eggs",
    ["Movement"] = "Motion", ["Movement +"] = "Motion", ["Character protection"] = "Motion",
    ["Travel"] = "Navigation", ["Waypoints"] = "Navigation", ["Places"] = "Navigation",
    ["Quick movement"] = "Navigation", ["Travel history"] = "Navigation",
    ["Players"] = "People", ["Player tools"] = "People", ["Troll"] = "Pranks", ["Favorites"] = "Saved",
    ["Avatar and tools"] = "Character", ["Avatar visibility"] = "Character", ["Tools and music"] = "Character",
    ["World"] = "Scene", ["Camera"] = "Scene", ["Lighting"] = "Scene", ["Visual effects"] = "Scene", ["Overlay"] = "Scene", ["Performance"] = "Scene",
    ["Command console (local)"] = "System", ["Settings"] = "System", ["Search"] = "System",
    ["Profiles"] = "System", ["Activity log"] = "System", ["Server info"] = "System", ["Rejoin"] = "System",
}
local categoryOrder = {Eggs = 1, Saved = 2, Motion = 3, Navigation = 4, People = 5, Pranks = 6, Character = 7, Scene = 8, System = 9}
local themeName = "violet"
local themes = {
    violet = {accent = Color3.fromRGB(112, 81, 184), toggle = Color3.fromRGB(91, 69, 155)},
    blue = {accent = Color3.fromRGB(48, 114, 190), toggle = Color3.fromRGB(39, 89, 155)},
    green = {accent = Color3.fromRGB(38, 145, 112), toggle = Color3.fromRGB(32, 111, 88)},
}
local toggleVisuals = {}
local function refreshTheme()
    local theme = themes[themeName]
    for i, page in ipairs(pages) do
        tabButtons[i].BackgroundColor3 = page == activePage and theme.accent or Color3.fromRGB(31, 42, 62)
    end
    for name, group in pairs(groups) do
        group.button.BackgroundColor3 = name == activeGroup and theme.accent or Color3.fromRGB(31, 42, 62)
    end
    for key, control in pairs(toggleVisuals) do
        control.BackgroundColor3 = flags[key] and theme.toggle or Color3.fromRGB(31, 42, 62)
    end
end
local function setTheme(name)
    if not themes[name] then return false end
    themeName = name
    refreshTheme()
    return true
end
updateBreadcrumb = function()
    if activePage and activeGroup then
        local sectionName = activePage.Name:gsub("Page$", "")
        brandSubtitle.Text = localize(activeGroup) .. "  /  " .. localize(sectionName)
    end
end
local function showPage(page, category)
    if activeGroup ~= category then
        if activeGroup then groups[activeGroup].scrollPosition = tabs.CanvasPosition end
        tabs.CanvasPosition = groups[category].scrollPosition or Vector2.new(0, 0)
    end
    activePage, activeGroup = page, category
    updateBreadcrumb()
    for i, other in ipairs(pages) do
        other.Visible = other == page and not minimized
        tabButtons[i].Visible = pageGroups[i] == category
    end
    refreshTheme()
    groups[category].lastPage = page
    if category == "Saved" and refreshFavorites then refreshFavorites() end
end
local function section(text)
    order, tabOrder, activeSection = 0, tabOrder + 1, text
    local category = categoryFor[text] or "System"
    local group = groups[category]
    if not group then
        local count = 0
        for _ in pairs(groups) do count = count + 1 end
        local groupButton = make("TextButton", {Name = "Group_" .. category, LayoutOrder = categoryOrder[category] or count + 1, Size = UDim2.new(0, 104, 0, 31), BackgroundColor3 = Color3.fromRGB(31, 42, 62), Text = category, TextColor3 = Color3.new(1, 1, 1), TextSize = 13, TextScaled = true, Font = Enum.Font.GothamBold}, groupsBar)
        make("UICorner", {CornerRadius = UDim.new(0, 7)}, groupButton)
        make("UITextSizeConstraint", {MinTextSize = 10, MaxTextSize = 13}, groupButton)
        bindCaption(groupButton, "Text", category)
        group = {button = groupButton}
        groups[category] = group
        connect(groupButton.MouseButton1Click, function()
            if group.lastPage then showPage(group.lastPage, category) end
        end)
    end
    local page = make("ScrollingFrame", {Name = text .. "Page", Size = UDim2.new(1, -16, 1, -165), Position = UDim2.new(0, 8, 0, 125), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 5, CanvasSize = UDim2.new(0, 0, 0, 0), Visible = false}, panel)
    local layout = make("UIListLayout", {Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder}, page)
    connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), function() page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8) end)
    local tab = make("TextButton", {LayoutOrder = tabOrder, Size = UDim2.new(0, math.max(90, #text * 8 + 20), 0, 29), BackgroundColor3 = Color3.fromRGB(40, 39, 58), Text = text, TextColor3 = Color3.new(1, 1, 1), TextSize = 12, TextScaled = true, Font = Enum.Font.Gotham, Visible = category == activeGroup}, tabs)
    make("UICorner", {CornerRadius = UDim.new(0, 5)}, tab)
    make("UITextSizeConstraint", {MinTextSize = 10, MaxTextSize = 13}, tab)
    bindCaption(tab, "Text", text)
    table.insert(pages, page)
    table.insert(tabButtons, tab)
    table.insert(pageGroups, category)
    if not group.lastPage then group.lastPage = page end
    connect(tab.MouseButton1Click, function() showPage(page, category) end)
    if text == "Search" then openSearch = function() if minimized then toggleMinimized() end; showPage(page, category) end end
    if text == "Favorites" then openFavorites = function() if minimized then toggleMinimized() end; showPage(page, category) end end
    if not activePage then showPage(page, category) end
    scroll = page
end
local function button(label, callback, suffix)
    order = order + 1
    local pinnable = activeSection ~= "Favorites" and label ~= "Unload hub" and not label:find("Hold to fly", 1, true) and not label:find("Hold car flight", 1, true)
    local row = make("Frame", {LayoutOrder = order, Size = UDim2.new(1, -6, 0, 48), BackgroundColor3 = Color3.fromRGB(27, 37, 55), BorderSizePixel = 0}, scroll)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, row)
    make("UIStroke", {Color = Color3.fromRGB(47, 62, 85), Thickness = 1}, row)
    local b = make("TextButton", {Size = UDim2.new(1, pinnable and -40 or 0, 1, 0), BackgroundColor3 = Color3.fromRGB(27, 37, 55), Text = label, TextColor3 = Color3.new(1, 1, 1), TextSize = 14, TextWrapped = true, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.Gotham}, row)
    make("UICorner", {CornerRadius = UDim.new(0, 8)}, b)
    make("UIPadding", {PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 6)}, b)
    make("UITextSizeConstraint", {MinTextSize = 10, MaxTextSize = 14}, b)
    bindCaption(b, "Text", label, suffix)
    local entry = {label = label, section = activeSection, callback = callback, object = b}
    table.insert(actionIndex, entry)
    if pinnable then
        local star = make("TextButton", {Name = "FavoriteToggle", Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(1, -35, 0.5, -16), BackgroundTransparency = 1, Text = "☆", TextColor3 = Color3.fromRGB(240, 207, 123), TextSize = 20, Font = Enum.Font.Gotham}, row)
        entry.star = star
        connect(star.MouseButton1Click, function()
            favorites[entry] = not favorites[entry] or nil
            star.Text = favorites[entry] and "★" or "☆"
            if refreshFavorites then refreshFavorites() end
            notify(favorites[entry] and "Added to favorites" or "Removed from favorites")
        end)
    end
    connect(b.MouseButton1Click, function()
        local ok, err = pcall(callback)
        if not ok then notify("Error: " .. tostring(err)) end
        if refreshFavorites then refreshFavorites() end
    end)
    return b
end
local function inputBox(placeholder, text)
    order = order + 1
    local box = make("TextBox", {LayoutOrder = order, Size = UDim2.new(1, -6, 0, 42), BackgroundColor3 = Color3.fromRGB(21, 30, 46), Text = text or "", PlaceholderText = placeholder, TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = Color3.fromRGB(170, 175, 185), TextSize = 14, ClearTextOnFocus = false, Font = Enum.Font.Gotham}, scroll)
    make("UICorner", {CornerRadius = UDim.new(0, 7)}, box)
    make("UIStroke", {Color = Color3.fromRGB(61, 79, 105), Thickness = 1}, box)
    bindCaption(box, "PlaceholderText", placeholder)
    return box
end
local setters = {}
local function toggle(label, key, change)
    local b
    local function set(enabled)
        local old = flags[key]
        if (not not old) == enabled then notify(b.Text); return end
        flags[key] = enabled
        if change then
            local ok, err = pcall(change, enabled)
            if not ok then flags[key] = old; error(err) end
        end
        b.Text = localize(label) .. (flags[key] and ": ON" or ": OFF")
        b.BackgroundColor3 = flags[key] and themes[themeName].toggle or Color3.fromRGB(31, 42, 62)
        notify(b.Text)
        if refreshFavorites then refreshFavorites() end
    end
    b = button(label, function() set(not flags[key]) end, function() return flags[key] and ": ON" or ": OFF" end)
    setters[key] = set
    toggleVisuals[key] = b
end
local function setNumber(box, key, min, max)
    local number = tonumber(box.Text)
    if not number or number ~= number or number < min or number > max then notify("Enter a number from " .. min .. " to " .. max); return false end
    values[key] = number
    notify(key .. " = " .. number)
    return true
end
local function findPlayer(text)
    local query = string.lower(text:match("^%s*(.-)%s*$"))
    if query == "" then return nil end
    local found
    for _, target in ipairs(Players:GetPlayers()) do
        if target ~= player then
            local name, display = string.lower(target.Name), string.lower(target.DisplayName)
            if name == query then return target end
            if name:sub(1, #query) == query or display:sub(1, #query) == query then
                if found then return nil end
                found = target
            end
        end
    end
    return found
end
local function teleport(destination)
    local character, _, root = characterParts()
    if not root then notify("Character is not ready"); return end
    local origin = root.CFrame
    character:PivotTo(destination)
    lastTeleport = origin
    local points = travelHistory.points
    while #points > travelHistory.index do table.remove(points) end
    if travelHistory.index == 0 or points[travelHistory.index] ~= origin then table.insert(points, origin) end
    table.insert(points, destination)
    while #points > 50 do table.remove(points, 1) end
    travelHistory.index = #points
    notify("Teleported")
end
