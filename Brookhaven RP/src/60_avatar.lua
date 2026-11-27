section("Avatar and tools")
toggle("Hide avatar locally", "localInvisible", function(enabled)
    if enabled and (flags.hideHead or flags.hideArms or flags.hideLegs or flags.hideTorso or flags.hideAccessories) then
        error("Disable individual avatar hiding first")
    end
    if not enabled then restoreVisibility() end
end)
button("Equip owned boombox", function()
    local backpack = player:FindFirstChildOfClass("Backpack")
    local _, humanoid = characterParts()
    if not backpack or not humanoid then notify("Character or backpack is not ready"); return end
    for _, tool in ipairs(backpack:GetChildren()) do
        local name = tool.Name:lower()
        if tool:IsA("Tool") and (name:find("boombox", 1, true) or name:find("boom box", 1, true)) then
            humanoid:EquipTool(tool)
            notify("Equipped an existing boombox")
            return
        end
    end
    notify("No boombox found in your backpack")
end)
