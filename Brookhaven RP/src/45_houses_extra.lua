section("House tools")

do
    local selectedLot
    local lotBox = inputBox("Lot name or owner")

    local function lots()
        return Workspace:FindFirstChild("001_Lots") or Workspace:FindFirstChild("Lots")
    end

    local function positionOf(object)
        if object:IsA("BasePart") then return object.CFrame end
        if object:IsA("Model") then return object:GetPivot() end
        for _, part in ipairs(object:GetDescendants()) do
            if part:IsA("BasePart") then return part.CFrame end
        end
        return nil
    end

    local function ownerOf(lot)
        local owner = lot:FindFirstChild("Owner") or lot:FindFirstChild("OwnerValue") or lot:FindFirstChild("HouseOwner")
        if owner and owner:IsA("StringValue") then return owner.Value end
        if owner and owner:IsA("ObjectValue") and owner.Value then return owner.Value.Name end
        local attribute = lot:GetAttribute("Owner")
        return attribute and tostring(attribute) or ""
    end

    button("Select house by lot or owner", function()
        local folder = lots()
        local query = lotBox.Text:match("^%s*(.-)%s*$"):lower()
        if query == "" then notify("Enter a lot or owner name"); return end
        if not folder then notify("House lots are not loaded"); return end
        local match
        for _, lot in ipairs(folder:GetChildren()) do
            local name = lot.Name:lower()
            local owner = ownerOf(lot):lower()
            if name:find(query, 1, true) or (owner ~= "" and owner:find(query, 1, true)) then
                if match then notify("More than one lot matches; be more specific"); return end
                match = lot
            end
        end
        selectedLot = match
        notify(match and ("Selected " .. match.Name) or "Lot not found")
    end)

    button("Select nearest house", function()
        local folder, root = lots(), extra.root()
        if not root then return end
        if not folder then notify("House lots are not loaded"); return end
        local nearest, distance
        for _, lot in ipairs(folder:GetChildren()) do
            local cf = positionOf(lot)
            if cf then
                local d = (cf.Position - root.Position).Magnitude
                if not distance or d < distance then nearest, distance = lot, d end
            end
        end
        selectedLot = nearest
        notify(nearest and ("Selected " .. nearest.Name) or "No loaded house found")
    end)

    button("Show selected house owner", function()
        if not selectedLot or not selectedLot.Parent then notify("Select a house first"); return end
        local owner = ownerOf(selectedLot)
        notify(selectedLot.Name .. " | owner: " .. (owner ~= "" and owner or "unknown"))
    end)

    button("Teleport to selected house", function()
        if not selectedLot or not selectedLot.Parent then notify("Select a house first"); return end
        local cf = positionOf(selectedLot)
        if cf then teleport(cf * CFrame.new(0, 5, 0)) else notify("No loaded house position") end
    end)

    local function selectedModel()
        if not selectedLot or not selectedLot.Parent then
            notify("Select a house first")
            return nil
        end
        local picked = selectedLot:FindFirstChild("HousePickedByPlayer")
        return picked and picked:FindFirstChild("HouseModel") or selectedLot
    end

    button("Teleport to selected house safe", function()
        local house = selectedModel()
        if not house then return end
        local safe = house:FindFirstChild("001_Safe", true)
        local door = safe and safe:FindFirstChild("SafeDoor", true)
        local cf = door and door:IsA("BasePart") and door.CFrame or (safe and positionOf(safe))
        if not cf then
            for _, object in ipairs(house:GetDescendants()) do
                if object:IsA("BasePart") and object.Name:lower():find("safe", 1, true) then
                    cf = object.CFrame
                    break
                end
            end
        end
        if cf then teleport(cf * CFrame.new(0, 3, 0)) else notify("No loaded safe found in selected house") end
    end)

    button("Disable selected house door collision locally", function()
        local house = selectedModel()
        if not house then return end
        local doors = house:FindFirstChild("001_HouseDoors", true)
        if not doors then notify("House doors are not loaded"); return end
        local count = 0
        for _, part in ipairs(doors:GetDescendants()) do
            if part:IsA("BasePart") then
                if doorOriginals[part] == nil then doorOriginals[part] = part.CanCollide end
                part.CanCollide = false
                count = count + 1
            end
        end
        notify(language == "ru" and ("Локально изменено дверных деталей: " .. count) or ("Changed " .. count .. " house door parts locally"))
    end)

    button("Ring selected house doorbell", function()
        local house = selectedModel()
        if not house then return end
        if type(fireclickdetector) ~= "function" then notify("Doorbell requires fireclickdetector support"); return end
        local bell = house:FindFirstChild("001_DoorBell", true)
        local detector = bell and bell:FindFirstChildWhichIsA("ClickDetector", true)
        if not detector then notify("House doorbell is not loaded"); return end
        local ok = pcall(fireclickdetector, detector)
        notify(ok and "Doorbell interaction requested" or "Doorbell interaction failed")
    end)

    button("Count loaded houses", function()
        local folder = lots()
        if folder then notify("Loaded lots: " .. #folder:GetChildren()) else notify("House lots are not loaded") end
    end)

    button("List loaded house names", function()
        local folder = lots()
        if not folder then notify("House lots are not loaded"); return end
        local names = {}
        for _, lot in ipairs(folder:GetChildren()) do table.insert(names, lot.Name) end
        table.sort(names)
        notify(#names > 0 and table.concat(names, ", ") or "No lots loaded")
    end)
end
