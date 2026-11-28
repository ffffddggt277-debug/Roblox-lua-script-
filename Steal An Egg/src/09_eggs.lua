-- The game's client modules are optional and may change after a game update.
-- No third-party code is loaded; all server requests require an explicit click.
section("Eggs")

do
    local TARGET_UNIVERSE = 10563114921
    local records, selectedUid, selectedIndex = {}, nil, 0
    local markerFolder, markersEnabled
    local lastFieldSync, lastOwnedSync = -math.huge, -math.huge
    local fieldSyncBusy, ownedSyncBusy = false, false
    local statusPrefix = "Eggs: "

    local function gameOnly()
        if game.GameId ~= TARGET_UNIVERSE then
            notify("Open Steal An Egg to use egg features")
            return false
        end
        return true
    end
    local function module(name)
        if not gameOnly() then return nil end
        local storage = game:GetService("ReplicatedStorage")
        local client = storage:FindFirstChild("Client")
        local source = client and client:FindFirstChild(name)
        if not source or not source:IsA("ModuleScript") then
            notify(localize("Game module unavailable") .. ": " .. name)
            return nil
        end
        local ok, result = pcall(require, source)
        if not ok or type(result) ~= "table" then
            notify(localize("Could not load game module") .. ": " .. name)
            return nil
        end
        return result
    end
    local function call(state, name, ...)
        if type(state[name]) ~= "function" then return false, nil end
        return pcall(state[name], ...)
    end
    -- Game modules use replicated snapshots; refresh them before reading.
    local function syncSnapshot(state, kind, force)
        local field = kind == "field"
        local last = field and lastFieldSync or lastOwnedSync
        local busy
        if field then busy = fieldSyncBusy else busy = ownedSyncBusy end
        local method = field and "SyncFieldEggs" or "SyncOwnedEggs"
        if busy or type(state[method]) ~= "function" or (not force and os.clock() - last < 1.5) then return end
        if field then fieldSyncBusy = true; lastFieldSync = os.clock()
        else ownedSyncBusy = true; lastOwnedSync = os.clock() end
        local ok = call(state, method)
        if field then fieldSyncBusy = false else ownedSyncBusy = false end
        if ok and alive then task.wait(0.2) end
        return ok
    end
    local function clearMarkers()
        if markerFolder then markerFolder:Destroy(); markerFolder = nil end
    end
    table.insert(extensionCleanups, clearMarkers)
    local function drawMarkers()
        clearMarkers()
        if not markersEnabled or #records == 0 then return end
        markerFolder = Instance.new("Folder")
        markerFolder.Name = "StealAnEggHubMarkers"
        markerFolder.Parent = Workspace
        for i = 1, math.min(#records, 60) do
            local record = records[i]
            local anchor = Instance.new("Part")
            anchor.Name = "Marker"
            anchor.Anchored = true
            anchor.CanCollide = false
            anchor.CanTouch = false
            anchor.CanQuery = false
            anchor.Transparency = 1
            anchor.Size = Vector3.new(1, 1, 1)
            anchor.CFrame = record.frame
            anchor.Parent = markerFolder
            local billboard = Instance.new("BillboardGui")
            billboard.Name = "EggLabel"
            billboard.Size = UDim2.new(0, 190, 0, 45)
            billboard.StudsOffset = Vector3.new(0, 3, 0)
            billboard.AlwaysOnTop = true
            billboard.Adornee = anchor
            billboard.Parent = anchor
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 1, 0)
            label.BackgroundTransparency = 1
            label.Text = record.name
            label.TextColor3 = Color3.fromRGB(255, 221, 104)
            label.TextStrokeTransparency = 0.2
            label.TextScaled = true
            label.Font = Enum.Font.GothamBold
            label.Parent = billboard
        end
    end
    local function refresh(quiet)
        local state = module("EggState")
        if not state then clearMarkers(); records = {}; selectedUid = nil; selectedIndex = 0; return false end
        syncSnapshot(state, "field", false)
        if not alive then return false end
        local ok, snapshot = call(state, "ReadFieldEggs")
        if not ok or type(snapshot) ~= "table" then
            clearMarkers(); records = {}; selectedUid = nil; selectedIndex = 0
            notify("Egg data unavailable; try syncing")
            return false
        end
        local source = type(snapshot.Records) == "table" and snapshot.Records or snapshot
        local _, _, root = characterParts()
        if not root then notify("Character is not ready"); return false end
        local found, seen = {}, {}
        for _, egg in pairs(source) do
            if type(egg) == "table" and type(egg.Uid) == "string" and not seen[egg.Uid]
                and (egg.State == "Slot" or egg.State == "Dropped") then
                local frame = egg.BoundsCFrame
                if typeof(frame) ~= "CFrame" then frame = egg.BottomCFrame end
                if typeof(frame) == "CFrame" then
                    local slotKey
                    if egg.Uid:match("^FirstAreaEgg_") then
                        if egg.AreaId ~= nil and egg.NestId ~= nil then
                            slotKey = tostring(egg.AreaId) .. ":" .. tostring(egg.NestId)
                        else
                            local area, slot = egg.Uid:match("_([^_:]+):(Slot_%d+)$")
                            if area and slot then slotKey = area .. ":" .. slot end
                        end
                    end
                    seen[egg.Uid] = true
                    found[#found + 1] = {
                        uid = egg.Uid, frame = frame, slotKey = slotKey,
                        name = tostring(egg.AssetCategory or egg.AreaId or "Egg"),
                        area = tostring(egg.AreaId or "?"),
                        distance = (frame.Position - root.Position).Magnitude,
                    }
                end
            end
        end
        table.sort(found, function(a, b)
            if a.distance == b.distance then return a.uid < b.uid end
            return a.distance < b.distance
        end)
        while #found > 200 do table.remove(found) end
        records = found
        selectedIndex = 0
        for i, record in ipairs(records) do if record.uid == selectedUid then selectedIndex = i; break end end
        if selectedIndex == 0 then selectedUid = nil end
        drawMarkers()
        if not quiet then notify(localize(statusPrefix) .. #records .. localize(" (up to 200 nearest)")) end
        return true
    end
    local function describe()
        local record = records[selectedIndex]
        if not record then notify("Select an egg first"); return end
        local _, _, root = characterParts()
        local distance = root and (record.frame.Position - root.Position).Magnitude or record.distance
        notify(string.format("%d/%d • %s • %s • %.0f studs", selectedIndex, #records, record.name, record.area, distance))
    end
    local function selectIndex(index)
        if #records == 0 and not refresh() then return end
        if #records == 0 then notify("No field eggs found"); return end
        selectedIndex = math.max(1, math.min(#records, index))
        selectedUid = records[selectedIndex].uid
        describe()
    end
    local function selectedFresh()
        local uid = selectedUid
        if not uid then notify("Select an egg first"); return nil end
        if not refresh() then return nil end
        if selectedUid ~= uid then notify("Selected egg is no longer available"); return nil end
        return records[selectedIndex]
    end
    button("Scan field eggs", refresh)
    local eggQuery = inputBox("Egg name or area")
    local function selectMatching()
        local query = eggQuery.Text:match("^%s*(.-)%s*$"):lower()
        if query == "" then notify("Enter an egg name or area"); return false end
        if not refresh() then return false end
        for index, egg in ipairs(records) do
            if egg.name:lower():find(query, 1, true) or egg.area:lower():find(query, 1, true) then
                selectIndex(index)
                return true
            end
        end
        notify("No matching field egg found")
        return false
    end
    button("Select nearest matching egg", selectMatching)
    button("Go to nearest matching egg", function()
        if selectMatching() then
            local egg = selectedFresh()
            if egg then teleport(egg.frame * CFrame.new(0, 3, 0)) end
        end
    end)
    button("Select nearest egg", function() if refresh() then selectIndex(1) end end)
    button("Select farthest egg", function() if refresh() then selectIndex(#records) end end)
    button("Select next egg", function() selectIndex(selectedIndex + 1) end)
    button("Select previous egg", function() selectIndex(selectedIndex - 1) end)
    button("Show selected egg", describe)
    button("Copy selected egg ID", function()
        local egg = selectedFresh()
        if egg then extra.copy(egg.uid) end
    end)
    button("Copy selected egg coordinates", function()
        local egg = selectedFresh()
        if egg then
            local p = egg.frame.Position
            extra.copy(string.format("%.1f, %.1f, %.1f", p.X, p.Y, p.Z))
        end
    end)
    button("Teleport near selected egg", function()
        local egg = selectedFresh()
        if egg then teleport(egg.frame * CFrame.new(0, 3, 0)) end
    end)
    button("Request selected egg", function()
        local egg = selectedFresh()
        if not egg then return end
        local state = module("EggState")
        if not state then return end
        local ok, accepted = call(state, "CarryFieldEgg", egg.uid, egg.slotKey)
        notify(ok and accepted == true and "Carry request accepted" or "Carry request was not confirmed")
    end)
    -- One request per activation: the server still decides whether it is allowed.
    local autoElapsed, autoBusy, autoGeneration = 0, false, 0
    toggle("Auto pick up nearby egg (once)", "autoEgg", function(enabled)
        if enabled and not gameOnly() then error("Open Steal An Egg") end
        autoElapsed = 0
        autoGeneration = autoGeneration + 1
    end)
    connect(RunService.Heartbeat, function(dt)
        if not flags.autoEgg or autoBusy or not alive then return end
        autoElapsed = autoElapsed + (tonumber(dt) or 0)
        if autoElapsed < 2 then return end
        autoElapsed, autoBusy = 0, true
        local generation = autoGeneration
        task.spawn(function()
            local ok, err = pcall(function()
                if not alive or not flags.autoEgg or generation ~= autoGeneration then return end
                if not refresh(true) then
                    if alive and flags.autoEgg and generation == autoGeneration then setters.autoEgg(false); notify("Auto pickup stopped: egg data unavailable") end
                    return
                end
                if not alive or not flags.autoEgg or generation ~= autoGeneration then return end
                local egg = records[1]
                local _, _, root = characterParts()
                if not egg or not root or (egg.frame.Position - root.Position).Magnitude > 10 then return end
                local state = module("EggState")
                if not state then
                    if alive and flags.autoEgg and generation == autoGeneration then setters.autoEgg(false); notify("Auto pickup stopped: egg data unavailable") end
                    return
                end
                if not alive or not flags.autoEgg or generation ~= autoGeneration then return end
                local called, accepted = call(state, "CarryFieldEgg", egg.uid, egg.slotKey)
                if alive and flags.autoEgg and generation == autoGeneration then
                    setters.autoEgg(false)
                    notify(called and accepted == true and "Carry request accepted" or "Carry request was not confirmed")
                end
            end)
            autoBusy = false
            if not ok and alive then
                if generation == autoGeneration then
                    if flags.autoEgg then setters.autoEgg(false) end
                    notify("Auto pickup stopped: " .. tostring(err))
                end
            end
        end)
    end)
    button("Request drop carried egg", function()
        local state = module("EggState")
        if not state then return end
        local ok, accepted = call(state, "DropFieldEgg", "PlayerRequest")
        notify(ok and accepted == true and "Drop request accepted" or "Drop request was not confirmed")
    end)
    toggle("Egg markers (refresh manually)", "eggMarkers", function(enabled)
        if enabled and not gameOnly() then error("Open Steal An Egg") end
        markersEnabled = enabled
        if enabled then
            if not refresh() then markersEnabled = false; clearMarkers(); error(localize("Egg data unavailable; try syncing")) end
        else clearMarkers() end
    end)

    section("Egg tools")
    button("Refresh field data from game", function()
        local state = module("EggState")
        if not state then return end
        if type(state.SyncFieldEggs) ~= "function" then notify("Egg sync unavailable"); return end
        local synced = syncSnapshot(state, "field", true)
        if not synced then notify("Egg sync unavailable"); return end
        refresh()
    end)
    button("Show own egg counts", function()
        local state = module("EggState")
        if not state then return end
        syncSnapshot(state, "owned", false)
        if not alive then return end
        local ok, owned = call(state, "ReadOwnerEggs", player.UserId)
        if not ok or type(owned) ~= "table" then notify("Owned egg data unavailable"); return end
        local count, ready = 0, 0
        for uid in pairs(owned) do
            count = count + 1
            if type(uid) == "string" then
                local checked, isReady = call(state, "IsReadyToHatch", uid)
                if checked and isReady == true then ready = ready + 1 end
            end
        end
        notify(localize("Owned eggs") .. ": " .. count .. " • " .. localize("Ready") .. ": " .. ready)
    end)
    button("Hatch ready eggs (up to 25)", function()
        local state = module("EggState")
        if not state then return end
        syncSnapshot(state, "owned", false)
        if not alive then return end
        local ok, owned = call(state, "ReadOwnerEggs", player.UserId)
        if not ok or type(owned) ~= "table" then notify("Owned egg data unavailable"); return end
        local attempted, accepted = 0, 0
        for uid, record in pairs(owned) do
            if not alive or attempted >= 25 then break end
            if type(uid) == "string" and type(record) == "table" and record.Placement ~= nil then
                local checked, ready = call(state, "IsReadyToHatch", uid)
                if checked and ready == true then
                    attempted = attempted + 1
                    local beganOk, began = call(state, "BeginHatch", uid)
                    if beganOk and began == true then
                        local finishedOk, finished = call(state, "FinishHatch", uid)
                        if finishedOk and finished == true then accepted = accepted + 1 end
                    end
                end
            end
        end
        notify(localize("Hatch requests accepted") .. ": " .. accepted .. "/" .. attempted)
    end)
    button("Go to own base", function()
        local state = module("PlotState")
        if not state then return end
        local ok, plot = call(state, "ResolvePlot")
        if not ok or type(plot) ~= "table" then notify("Own base is not loaded"); return end
        local point = plot.CenterPoint or plot.PetArea
        if point and point:IsA("BasePart") then teleport(point.CFrame * CFrame.new(0, 4, 0))
        else notify("Own base point not found") end
    end)
    button("Go to own treadmill", function()
        local state = module("PlotState")
        if not state then return end
        local ok, plot = call(state, "ResolvePlot")
        local folder = ok and type(plot) == "table" and plot.PlotFolder
        local treadmill = folder and folder:FindFirstChild("TreadmillBottom", true)
        if treadmill and treadmill:IsA("BasePart") then teleport(treadmill.CFrame * CFrame.new(0, 4, 0))
        else notify("Own treadmill not found") end
    end)
    section("Own eggs")
    local ownEggs, selectedOwn = {}, nil
    local function refreshOwn()
        local eggs, plots = module("EggState"), module("PlotState")
        if not eggs or not plots then return false end
        syncSnapshot(eggs, "owned", false)
        if not alive then return false end
        local ok, data = call(eggs, "ReadOwnerEggs", player.UserId)
        local plotOk, plot = call(plots, "ResolvePlot")
        local center = plotOk and type(plot) == "table" and plot.CenterPoint
        if not ok or type(data) ~= "table" or not center or not center:IsA("BasePart") then
            notify("Own eggs or base are unavailable")
            return false
        end
        local _, _, root = characterParts()
        if not root then notify("Character is not ready"); return false end
        local result = {}
        for uid, record in pairs(data) do
            local placement = type(record) == "table" and record.Placement
            local localFrame = type(placement) == "table" and placement.LocalCFrame
            if type(uid) == "string" and typeof(localFrame) == "CFrame" then
                local frame = center.CFrame * localFrame
                local checked, ready = call(eggs, "IsReadyToHatch", uid)
                result[#result + 1] = {uid = uid, frame = frame, ready = checked and ready == true,
                    distance = (frame.Position - root.Position).Magnitude,
                    name = tostring(record.AssetCategory or "Egg")}
            end
        end
        table.sort(result, function(a, b)
            if a.distance == b.distance then return a.uid < b.uid end
            return a.distance < b.distance
        end)
        ownEggs = result
        local exists = false
        for _, egg in ipairs(ownEggs) do if egg.uid == selectedOwn then exists = true; break end end
        if not exists then selectedOwn = nil end
        notify(localize("Placed eggs") .. ": " .. #ownEggs)
        return true
    end
    local function ownRecord()
        for _, egg in ipairs(ownEggs) do if egg.uid == selectedOwn then return egg end end
        return nil
    end
    local function describeOwn()
        local egg = ownRecord()
        if not egg then notify("Select an owned egg first"); return end
        notify(egg.name .. " • " .. localize(egg.ready and "Ready to hatch" or "Not ready") ..
            " • " .. string.format("%.0f studs", egg.distance))
    end
    button("Scan placed eggs", refreshOwn)
    button("Select nearest owned egg", function()
        if not refreshOwn() then return end
        selectedOwn = ownEggs[1] and ownEggs[1].uid
        describeOwn()
    end)
    button("Select next ready egg", function()
        if not refreshOwn() then return end
        local start = 0
        for i, egg in ipairs(ownEggs) do if egg.uid == selectedOwn then start = i; break end end
        for offset = 1, #ownEggs do
            local egg = ownEggs[((start + offset - 1) % #ownEggs) + 1]
            if egg.ready then selectedOwn = egg.uid; describeOwn(); return end
        end
        notify("No ready placed eggs found")
    end)
    button("Show selected owned egg", describeOwn)
    button("Go to selected owned egg", function()
        if not selectedOwn then notify("Select an owned egg first"); return end
        if not refreshOwn() then return end
        local egg = ownRecord()
        if egg then teleport(egg.frame * CFrame.new(0, 3, 0)) else notify("Owned egg no longer available") end
    end)
    button("Hatch selected owned egg", function()
        if not selectedOwn then notify("Select an owned egg first"); return end
        if not refreshOwn() then return end
        local egg = ownRecord()
        if not egg then notify("Owned egg no longer available"); return end
        if not egg.ready then notify("Selected egg is not ready"); return end
        local state = module("EggState")
        if not state then return end
        local ok, began = call(state, "BeginHatch", egg.uid)
        if not ok or began ~= true then notify("Hatch request was not accepted"); return end
        local finishedOk, finished = call(state, "FinishHatch", egg.uid)
        notify(finishedOk and finished == true and "Hatch request accepted" or "Hatch completion was not confirmed")
    end)
    button("Copy selected owned egg ID", function()
        if selectedOwn then extra.copy(selectedOwn) else notify("Select an owned egg first") end
    end)

end
