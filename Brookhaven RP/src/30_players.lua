section("Players")
local playerBox = inputBox("Player username or unique prefix")
button("Teleport to player", function()
    local target = findPlayer(playerBox.Text)
    local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
    if not root then notify("Player not found or not ready; enter a unique name"); return end
    teleport(root.CFrame * CFrame.new(0, 0, 3))
end)
toggle("Spectate player", "spectate", function(enabled)
    if enabled then
        selectedPlayer = findPlayer(playerBox.Text)
        if not selectedPlayer then error("Player not found; enter a unique name") end
    else selectedPlayer = nil; resetCamera() end
end)
toggle("Player ESP", "esp", setEsp)
