section("Search")

do
    local query = inputBox("Search action or section")
    local page = scroll
    local results, resultConnections = {}, {}

    local function normalize(value)
        local pairs = {
            {"А", "а"}, {"Б", "б"}, {"В", "в"}, {"Г", "г"}, {"Д", "д"},
            {"Е", "е"}, {"Ё", "ё"}, {"Ж", "ж"}, {"З", "з"}, {"И", "и"},
            {"Й", "й"}, {"К", "к"}, {"Л", "л"}, {"М", "м"}, {"Н", "н"},
            {"О", "о"}, {"П", "п"}, {"Р", "р"}, {"С", "с"}, {"Т", "т"},
            {"У", "у"}, {"Ф", "ф"}, {"Х", "х"}, {"Ц", "ц"}, {"Ч", "ч"},
            {"Ш", "ш"}, {"Щ", "щ"}, {"Ъ", "ъ"}, {"Ы", "ы"}, {"Ь", "ь"},
            {"Э", "э"}, {"Ю", "ю"}, {"Я", "я"},
        }
        value = value:lower()
        for _, pair in ipairs(pairs) do value = value:gsub(pair[1], pair[2]) end
        return value
    end

    local function clearResults()
        disconnectAll(resultConnections)
        for _, item in ipairs(results) do item:Destroy() end
        table.clear(results)
    end

    button("Search hub actions", function()
        clearResults()
        local term = normalize(query.Text:match("^%s*(.-)%s*$"))
        if term == "" then notify("Enter an action or section name"); return end
        local matched, displayed = 0, 0
        for _, entry in ipairs(actionIndex) do
            if entry.section ~= "Search" then
                local text = normalize(entry.label .. " " .. entry.section .. " " .. localize(entry.label) .. " " .. localize(entry.section))
                if entry.section == "Brookhaven car" then text = text .. " транспорт машина автомобиль vehicle" end
                if text:find(term, 1, true) then
                    matched = matched + 1
                    if displayed < 40 then
                        displayed = displayed + 1
                        local result = make("TextButton", {
                            Name = "SearchResult", LayoutOrder = 1000 + displayed,
                            Size = UDim2.new(1, -6, 0, 38),
                            BackgroundColor3 = Color3.fromRGB(46, 78, 101),
                            Text = localize(entry.section) .. ": " .. entry.object.Text,
                            TextColor3 = Color3.new(1, 1, 1), TextSize = 12,
                            TextWrapped = true, Font = Enum.Font.Gotham,
                        }, page)
                        make("UICorner", {CornerRadius = UDim.new(0, 5)}, result)
                        table.insert(results, result)
                        local selected = entry
                        connect(result.MouseButton1Click, function()
                            local ok, err = pcall(selected.callback)
                            if not ok then notify("Error: " .. tostring(err)); return end
                            if alive then result.Text = localize(selected.section) .. ": " .. selected.object.Text end
                        end, resultConnections)
                    end
                end
            end
        end
        notify("Found " .. matched .. " actions; showing " .. displayed)
    end)

    button("Clear search results", function()
        clearResults()
        query.Text = ""
        notify("Search cleared")
    end)

    table.insert(extensionCleanups, clearResults)
end
