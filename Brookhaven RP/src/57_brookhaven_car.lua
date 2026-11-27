section("Brookhaven car")

do
    local speedBox = inputBox("Brookhaven speed (1-300)", "80")
    local turboBox = inputBox("Brookhaven turbo (0-300)", "50")

    local function ownCar()
        local vehicles = Workspace:FindFirstChild("Vehicles")
        return vehicles and vehicles:FindFirstChild(player.Name .. "Car")
    end

    local function controls(car)
        local targets = {}
        for _, containerName in ipairs({"Seats", "Body"}) do
            local container = car:FindFirstChild(containerName)
            local seat = container and container:FindFirstChild("VehicleSeat")
            if seat then
                for _, name in ipairs({"MaxSpeed", "TopSpeed"}) do
                    local value = seat:FindFirstChild(name)
                    if value and (value:IsA("NumberValue") or value:IsA("IntValue")) then
                        table.insert(targets, {object = value, kind = "speed"})
                    end
                end
                local turbo = seat:FindFirstChild("Turbo")
                if turbo and turbo:IsA("StringValue") then
                    table.insert(targets, {object = turbo, kind = "turbo"})
                end
            end
        end
        return targets
    end

    button("Apply Brookhaven car speed and turbo", function()
        local speed = extra.number(speedBox, 1, 300)
        local turbo = extra.number(turboBox, 0, 300)
        if not speed or not turbo then return end
        local car = ownCar()
        if not car then notify("Your Brookhaven car is not loaded"); return end
        local targets = controls(car)
        if #targets == 0 then notify("No supported speed or turbo values found"); return end
        local changed = 0
        for _, item in ipairs(targets) do
            local value = item.kind == "turbo" and tostring(turbo) or speed
            if item.kind == "speed" and item.object:IsA("IntValue") then value = math.floor(speed) end
            if extra.set("brookhavenCar", item.object, "Value", value) then changed = changed + 1 end
        end
        notify(language == "ru" and ("Локально изменено параметров машины: " .. changed .. " из " .. #targets) or ("Changed " .. changed .. " of " .. #targets .. " car values locally"))
    end)

    button("Restore Brookhaven car values", function()
        extra.restore("brookhavenCar")
        notify("Brookhaven car values restored locally")
    end)

    button("Show Brookhaven car controls", function()
        local car = ownCar()
        if not car then notify("Your Brookhaven car is not loaded"); return end
        local targets = controls(car)
        local entries = {}
        for _, item in ipairs(targets) do
            table.insert(entries, item.object.Name .. ": " .. tostring(item.object.Value))
        end
        notify(#entries > 0 and table.concat(entries, " | ") or "No supported speed or turbo values found")
    end)
end
