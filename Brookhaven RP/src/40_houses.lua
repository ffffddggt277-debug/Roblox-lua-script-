section("Houses")
button("Disable nearby door collision (local)", function()
    local _, _, root = characterParts()
    if not root then notify("Character is not ready"); return end
    local count = 0
    for _, part in ipairs(Workspace:GetDescendants()) do
        if part:IsA("BasePart") and (part.Position - root.Position).Magnitude <= 30 then
            local name = part.Name:lower()
            if name:find("door", 1, true) or name:find("lock", 1, true) then
                if doorOriginals[part] == nil then doorOriginals[part] = part.CanCollide end
                part.CanCollide = false
                count = count + 1
            end
        end
    end
    notify("Changed " .. count .. " nearby parts locally")
end)
button("Restore nearby doors", function() restoreDoors(); notify("Door collisions restored") end)
button("Teleport to nearest named safe", function()
    local _, _, root = characterParts()
    if not root then notify("Character is not ready"); return end
    local closest, distance
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("BasePart") and object.Name:lower():find("safe", 1, true) then
            local d = (object.Position - root.Position).Magnitude
            if not distance or d < distance then closest, distance = object, d end
        end
    end
    if closest then teleport(closest.CFrame * CFrame.new(0, 3, 0)) else notify("No loaded safe part found") end
end)
