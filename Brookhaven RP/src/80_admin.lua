section("Command console (local)")

do
    local commandBox = inputBox("help, speed 50, fly, tp name ...")
    local commands = {}
    local aliases = {}

    local function register(name, description, handler, shortcut)
        commands[name] = {description = description, handler = handler}
        for _, alias in ipairs(shortcut or {}) do aliases[alias] = name end
    end

    local function numeric(argument, minimum, maximum)
        local n = tonumber(argument)
        if not n or n ~= n or n < minimum or n > maximum then
            error("Expected a number from " .. minimum .. " to " .. maximum)
        end
        return n
    end

    local function setToggle(name, state)
        local setter = setters[name]
        if not setter then error("Unknown toggle: " .. tostring(name)) end
        setter(state)
    end

    register("help", "help [command]", function(argument)
        if argument ~= "" then
            local name = aliases[argument] or argument
            local entry = commands[name]
            notify(entry and entry.description or "Command not found")
            return
        end
        local names = {}
        for name in pairs(commands) do table.insert(names, name) end
        table.sort(names)
        notify(table.concat(names, ", "))
    end, {"commands"})

    register("speed", "speed NUMBER (1-300)", function(argument)
        values.speed = numeric(argument, 1, 300)
        speedBox.Text = tostring(values.speed)
        setToggle("speed", true)
    end, {"walkspeed", "ws"})

    register("jump", "jump NUMBER (1-300)", function(argument)
        values.jump = numeric(argument, 1, 300)
        jumpBox.Text = tostring(values.jump)
        setToggle("jump", true)
    end, {"jumppower", "jp"})

    register("flyspeed", "flyspeed NUMBER (1-200)", function(argument)
        values.fly = numeric(argument, 1, 200)
        flyBox.Text = tostring(values.fly)
        notify("Flight speed set")
    end)

    register("carspeed", "carspeed NUMBER (1-300)", function(argument)
        values.vehicle = numeric(argument, 1, 300)
        vehicleBox.Text = tostring(values.vehicle)
        setToggle("vehicle", true)
    end, {"vehiclespeed"})

    register("nitrospeed", "nitrospeed NUMBER (1-300)", function(argument)
        values.nitro = numeric(argument, 1, 300)
        nitroBox.Text = tostring(values.nitro)
        notify("Nitro limit set")
    end)

    local toggleNames = {
        fly = "fly", noclip = "noclip", esp = "esp", names = "nameEsp",
        bright = "bright", nitro = "nitro", infjump = "infiniteJump",
        antiafk = "antiAfk", hide = "localInvisible", vehicle = "vehicle",
        autorotate = "noAutoRotate", shadows = "noShadows", loop = "audioLoop",
    }

    for name, key in pairs(toggleNames) do
        local toggleKey = key
        register(name, name .. " (toggle)", function()
            setToggle(toggleKey, not flags[toggleKey])
        end)
    end

    register("on", "on NAME: enable a toggle", function(argument)
        local key = toggleNames[argument]
        if not key then error("Unknown toggle") end
        setToggle(key, true)
    end)

    register("off", "off NAME: disable a toggle", function(argument)
        local key = toggleNames[argument]
        if not key then error("Unknown toggle") end
        setToggle(key, false)
    end)

    register("save", "save: save current position", function()
        local root = extra.root()
        if root then savedPosition = root.CFrame; notify("Position saved") end
    end)

    register("back", "back: return to saved position", function()
        if savedPosition then teleport(savedPosition) else notify("Save a position first") end
    end)

    register("mark", "mark NAME: save a named waypoint", function(argument)
        if argument == "" or #argument > 40 then error("Enter a waypoint name (1-40 characters)") end
        local root = extra.root()
        if root then extra.waypoints[argument] = root.CFrame; notify("Waypoint saved: " .. argument) end
    end)

    register("goto", "goto NAME: return to a named waypoint", function(argument)
        if extra.waypoints[argument] then teleport(extra.waypoints[argument]) else notify("Waypoint not found") end
    end)

    register("delmark", "delmark NAME: delete a waypoint", function(argument)
        if extra.waypoints[argument] then
            extra.waypoints[argument] = nil
            notify("Waypoint deleted")
        else
            notify("Waypoint not found")
        end
    end)

    register("marks", "marks: list saved waypoints", function()
        local names = {}
        for name in pairs(extra.waypoints) do table.insert(names, name) end
        table.sort(names)
        notify(#names == 0 and "No waypoints saved" or table.concat(names, ", "))
    end)

    register("coords", "coords: show current coordinates", function()
        local root = extra.root()
        if root then
            local p = root.Position
            notify(string.format("X %.1f | Y %.1f | Z %.1f", p.X, p.Y, p.Z))
        end
    end, {"position"})

    register("tp", "tp USERNAME: teleport near a player", function(argument)
        local target = findPlayer(argument)
        local root = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
        if root then teleport(root.CFrame * CFrame.new(0, 0, 3)) else notify("Player not found or not ready") end
    end)

    register("view", "view USERNAME: spectate a player", function(argument)
        if flags.spectate then setToggle("spectate", false) end
        playerBox.Text = argument
        setToggle("spectate", true)
    end, {"spectate"})

    register("unview", "unview: return camera to self", function()
        if flags.spectate then setToggle("spectate", false) else resetCamera() end
        notify("Camera returned to your character")
    end)

    register("sit", "sit: sit down", function()
        local humanoid = extra.humanoid()
        if humanoid then humanoid.Sit = true; notify("Sit requested") end
    end)

    register("stand", "stand: stand up", function()
        local humanoid = extra.humanoid()
        if humanoid then
            if flags.fly then setToggle("fly", false) end
            humanoid.Sit = false
            humanoid.PlatformStand = false
            humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
            notify("Stand requested")
        end
    end)

    register("reset", "reset: reset your character", function()
        local humanoid = extra.humanoid()
        if humanoid then humanoid.Health = 0; notify("Character reset requested") end
    end)

    register("stop", "stop: clear your movement velocity", function()
        local root = extra.root()
        if root then root.AssemblyLinearVelocity = Vector3.new(0, 0, 0); notify("Velocity cleared locally") end
    end)

    register("gravity", "gravity NUMBER (0-500), or gravity reset", function(argument)
        if argument == "reset" then extra.restore("gravity"); notify("Gravity restored"); return end
        local value = numeric(argument, 0, 500)
        if not extra.set("gravity", Workspace, "Gravity", value) then error("Gravity unavailable") end
        notify("Gravity changed locally")
    end)

    register("fov", "fov NUMBER (1-120), or fov reset", function(argument)
        if argument == "reset" then extra.restore("camera"); notify("Field of view restored"); return end
        local value = numeric(argument, 1, 120)
        if not Workspace.CurrentCamera or not extra.set("camera", Workspace.CurrentCamera, "FieldOfView", value) then error("Camera unavailable") end
        notify("Field of view changed")
    end)

    register("time", "time NUMBER (0-24), or time reset", function(argument)
        if flags.bright then error("Disable fullbright before editing lighting") end
        if argument == "reset" then extra.restore("lightingTime"); notify("Local time restored"); return end
        local value = numeric(argument, 0, 24)
        if not extra.set("lightingTime", Lighting, "ClockTime", value) then error("Lighting unavailable") end
        notify("Local time changed")
    end)

    register("brake", "brake: stop horizontal vehicle motion", function()
        local seat = extra.seat()
        if seat then
            seat.AssemblyLinearVelocity = Vector3.new(0, seat.AssemblyLinearVelocity.Y, 0)
            notify("Vehicle braking requested")
        end
    end)

    register("unload", "unload: disable and remove the hub", unload)

    button("Run command", function()
        local name, argument = commandBox.Text:lower():match("^%s*/?(%S+)%s*(.-)%s*$")
        local canonical = aliases[name] or name
        local entry = canonical and commands[canonical]
        if not entry then notify("Unknown command; use help"); return end
        entry.handler(argument or "")
    end)
end
