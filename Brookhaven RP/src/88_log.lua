section("Activity log")

do
    local logPage = scroll
    local rows = {}
    local sequence = 100

    local function clearLog()
        for _, row in ipairs(rows) do row:Destroy() end
        table.clear(rows)
    end

    button("Clear activity log", function()
        clearLog()
        notify("Activity log cleared")
    end)

    eventFeed = function(message)
        if not alive then return end
        sequence = sequence + 1
        local row = make("TextLabel", {
            Name = "ActivityRow", LayoutOrder = sequence,
            Size = UDim2.new(1, -6, 0, 42), BackgroundColor3 = Color3.fromRGB(36, 43, 58),
            Text = tostring(message), TextColor3 = Color3.fromRGB(220, 230, 245),
            TextWrapped = true, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
            Font = Enum.Font.Gotham,
        }, logPage)
        make("UICorner", {CornerRadius = UDim.new(0, 5)}, row)
        table.insert(rows, row)
        if #rows > 50 then table.remove(rows, 1):Destroy() end
    end

    table.insert(extensionCleanups, function()
        eventFeed = nil
        clearLog()
    end)
end
