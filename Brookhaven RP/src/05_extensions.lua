-- Shared facilities for optional tools. Each group can restore only its own changes.
local extra = {
    originals = {},
    waypoints = {},
}

function extra.remember(group, object, property)
    if not object then
        return false
    end
    local groups = extra.originals
    groups[group] = groups[group] or {}
    groups[group][object] = groups[group][object] or {}
    local properties = groups[group][object]
    if properties[property] == nil then
        local ok, value = pcall(function()
            return object[property]
        end)
        if not ok or value == nil then
            return false
        end
        properties[property] = {value = value}
    end
    return true
end

function extra.set(group, object, property, value)
    if not extra.remember(group, object, property) then
        return false
    end
    return pcall(function()
        object[property] = value
    end)
end

function extra.restore(group)
    local objects = extra.originals[group]
    if not objects then
        return
    end
    for object, properties in pairs(objects) do
        for property, original in pairs(properties) do
            pcall(function()
                object[property] = original.value
            end)
        end
    end
    extra.originals[group] = nil
end

function extra.restoreAll()
    local groups = {}
    for name in pairs(extra.originals) do
        table.insert(groups, name)
    end
    for _, name in ipairs(groups) do
        extra.restore(name)
    end
end

table.insert(extensionCleanups, extra.restoreAll)

function extra.number(box, min, max)
    local n = tonumber(box.Text)
    if not n or n ~= n or n < min or n > max then
        notify("Enter a number from " .. min .. " to " .. max)
        return nil
    end
    return n
end

function extra.root()
    local _, _, root = characterParts()
    if not root then
        notify("Character is not ready")
    end
    return root
end

function extra.humanoid()
    local _, humanoid = characterParts()
    if not humanoid then
        notify("Character is not ready")
    end
    return humanoid
end

function extra.seat()
    local _, humanoid = characterParts()
    local seat = humanoid and humanoid.SeatPart
    if not seat or not seat:IsA("VehicleSeat") then
        notify("Sit in a VehicleSeat first")
        return nil
    end
    return seat
end

function extra.copy(text)
    if type(setclipboard) ~= "function" then
        notify("Clipboard is unavailable in this executor")
        return
    end
    local ok = pcall(setclipboard, tostring(text))
    notify(ok and "Copied to clipboard" or "Clipboard is unavailable")
end

function extra.target()
    local target = findPlayer(extra.playerQuery and extra.playerQuery.Text or "")
    if not target then
        notify("Enter a unique player name in Players")
    end
    return target
end
