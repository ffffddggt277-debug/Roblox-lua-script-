section("Favorites")

do
    local page = scroll
    local rows, rowConnections = {}, {}
    local hint = make("TextLabel", {
        Name = "FavoritesHint", LayoutOrder = 2, Size = UDim2.new(1, -6, 0, 42),
        BackgroundTransparency = 1, Text = "Tap ☆ on an action to pin it here",
        TextColor3 = Color3.fromRGB(174, 164, 198), TextSize = 13,
        TextWrapped = true, Font = Enum.Font.Gotham,
    }, page)

    bindCaption(hint, "Text", "Tap ☆ on an action to pin it here")

    local function clearRows()
        disconnectAll(rowConnections)
        for _, row in ipairs(rows) do row:Destroy() end
        table.clear(rows)
    end

    refreshFavorites = function()
        clearRows()
        local count = 0
        for _, entry in ipairs(actionIndex) do
            if favorites[entry] then
                count = count + 1
                local result = make("TextButton", {
                    Name = "FavoriteAction", LayoutOrder = 100 + count,
                    Size = UDim2.new(1, -6, 0, 42), BackgroundColor3 = Color3.fromRGB(56, 48, 78),
                    Text = localize(entry.section) .. " / " .. entry.object.Text,
                    TextColor3 = Color3.fromRGB(250, 246, 255), TextSize = 13,
                    TextWrapped = true, Font = Enum.Font.Gotham,
                }, page)
                make("UICorner", {CornerRadius = UDim.new(0, 7)}, result)
                table.insert(rows, result)
                local chosen = entry
                connect(result.MouseButton1Click, function()
                    local ok, err = pcall(chosen.callback)
                    if not ok then notify("Error: " .. tostring(err)) end
                    if alive and refreshFavorites then refreshFavorites() end
                end, rowConnections)
            end
        end
        hint.Visible = count == 0
    end

    button("Clear favorites", function()
        for entry in pairs(favorites) do
            if entry.star then entry.star.Text = "☆" end
            favorites[entry] = nil
        end
        refreshFavorites()
        notify("Favorites cleared")
    end)

    table.insert(extensionCleanups, function()
        refreshFavorites = nil
        clearRows()
    end)
end
