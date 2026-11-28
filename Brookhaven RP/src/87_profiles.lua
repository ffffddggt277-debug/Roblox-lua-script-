section("Profiles")

do
    local profileName = inputBox("Profile name")
    local path = "BrookhavenHubProfiles.json"
    local ranges = {
        speed = {1, 300},
        jump = {1, 300},
        fly = {1, 200},
        vehicle = {1, 300},
        nitro = {1, 300},
    }

    local function validNumber(value, minimum, maximum)
        return type(value) == "number" and value == value and value >= minimum and value <= maximum
    end

    local function validName(name)
        return type(name) == "string" and #name >= 1 and #name <= 40 and not name:find("[%c]")
    end

    local function getName()
        local name = profileName.Text:match("^%s*(.-)%s*$")
        if not validName(name) then
            notify("Enter a profile name (1-40 characters)")
            return nil
        end
        return name
    end

    local function available(write)
        if type(isfile) ~= "function" or type(readfile) ~= "function" or (write and type(writefile) ~= "function") then
            notify("Executor file access is unavailable")
            return false
        end
        return true
    end

    local function readProfiles()
        if not available(false) then return nil end
        local okExists, exists = pcall(isfile, path)
        if not okExists then notify("Cannot access profiles file"); return nil end
        if not exists then return {version = 1, profiles = {}} end
        local okRead, raw = pcall(readfile, path)
        if not okRead or type(raw) ~= "string" or #raw > 262144 then
            notify("Profiles file could not be read or is too large")
            return nil
        end
        local okDecode, data = pcall(function() return game:GetService("HttpService"):JSONDecode(raw) end)
        if not okDecode or type(data) ~= "table" or data.version ~= 1 or type(data.profiles) ~= "table" then
            notify("Profiles file is invalid; it was not overwritten")
            return nil
        end
        return data
    end

    local function writeProfiles(data)
        if not available(true) then return false end
        local okEncode, raw = pcall(function() return game:GetService("HttpService"):JSONEncode(data) end)
        if not okEncode or type(raw) ~= "string" or #raw > 262144 then
            notify("Profiles could not be encoded or are too large")
            return false
        end
        local okWrite = pcall(writefile, path, raw)
        if not okWrite then notify("Could not write profiles file"); return false end
        return true
    end

    local function encodeFrame(frame)
        local ok, parts = pcall(function() return {frame:GetComponents()} end)
        if not ok or #parts ~= 12 then return nil end
        for _, n in ipairs(parts) do
            if not validNumber(n, -10000000, 10000000) then return nil end
        end
        return parts
    end

    local function decodeFrame(parts)
        if type(parts) ~= "table" or #parts ~= 12 then return nil end
        for _, n in ipairs(parts) do
            if not validNumber(n, -10000000, 10000000) then return nil end
        end
        local ok, frame = pcall(function() return CFrame.new(table.unpack(parts)) end)
        return ok and frame or nil
    end

    local function collectProfile()
        local result = {values = {}, waypoints = {}, language = language, theme = themeName, favorites = {}}
        for _, entry in ipairs(actionIndex) do
            if favorites[entry] then
                table.insert(result.favorites, {section = entry.section, label = entry.label})
                if #result.favorites > 250 then return nil end
            end
        end
        for key, range in pairs(ranges) do
            if not validNumber(values[key], range[1], range[2]) then return nil end
            result.values[key] = values[key]
        end
        local count = 0
        for name, frame in pairs(extra.waypoints) do
            count = count + 1
            if count > 100 or not validName(name) then return nil end
            local parts = encodeFrame(frame)
            if not parts then return nil end
            result.waypoints[name] = parts
        end
        if savedPosition then
            result.savedPosition = encodeFrame(savedPosition)
            if not result.savedPosition then return nil end
        end
        return result
    end

    local function validateProfile(profile)
        if type(profile) ~= "table" or type(profile.values) ~= "table" or type(profile.waypoints) ~= "table" then return nil end
        if profile.language ~= "en" and profile.language ~= "ru" then return nil end
        local validated = {values = {}, waypoints = {}, language = profile.language}
        if profile.theme ~= nil then
            if type(profile.theme) ~= "string" or not themes[profile.theme] then return nil end
            validated.theme = profile.theme
        end
        if profile.favorites ~= nil then
            if type(profile.favorites) ~= "table" or #profile.favorites > 250 then return nil end
            local count = 0
            for index in pairs(profile.favorites) do
                if type(index) ~= "number" or index % 1 ~= 0 or index < 1 or index > #profile.favorites then return nil end
                count = count + 1
            end
            if count ~= #profile.favorites then return nil end
            validated.favorites = {}
            for _, item in ipairs(profile.favorites) do
                if type(item) ~= "table" or type(item.section) ~= "string" or type(item.label) ~= "string"
                    or #item.section > 160 or #item.label > 160 then return nil end
                table.insert(validated.favorites, {section = item.section, label = item.label})
            end
        end
        for key, range in pairs(ranges) do
            local value = profile.values[key]
            if not validNumber(value, range[1], range[2]) then return nil end
            validated.values[key] = value
        end
        local count = 0
        for name, parts in pairs(profile.waypoints) do
            count = count + 1
            if count > 100 or not validName(name) then return nil end
            local frame = decodeFrame(parts)
            if not frame then return nil end
            validated.waypoints[name] = frame
        end
        if profile.savedPosition ~= nil then
            validated.savedPosition = decodeFrame(profile.savedPosition)
            if not validated.savedPosition then return nil end
        end
        return validated
    end

    button("Save profile", function()
        local name = getName()
        if not name then return end
        local data, profile = readProfiles(), collectProfile()
        if not data then return end
        if not profile then notify("Settings or waypoints cannot be saved"); return end
        local count = 0
        for _ in pairs(data.profiles) do count = count + 1 end
        if count >= 10 and data.profiles[name] == nil then notify("Profile limit is 10"); return end
        data.profiles[name] = profile
        if writeProfiles(data) then notify("Profile saved: " .. name) end
    end)

    button("Load profile", function()
        local name = getName()
        if not name then return end
        local data = readProfiles()
        if not data then return end
        local source = data.profiles[name]
        if not source then notify("Profile not found"); return end
        local profile = validateProfile(source)
        if not profile then notify("Profile is invalid; nothing was loaded"); return end
        for key, value in pairs(profile.values) do values[key] = value end
        speedBox.Text = tostring(values.speed)
        jumpBox.Text = tostring(values.jump)
        flyBox.Text = tostring(values.fly)
        vehicleBox.Text = tostring(values.vehicle)
        nitroBox.Text = tostring(values.nitro)
        extra.waypoints = profile.waypoints
        savedPosition = profile.savedPosition
        setLanguage(profile.language)
        if profile.theme then setTheme(profile.theme) end
        if profile.favorites then
            for entry in pairs(favorites) do
                favorites[entry] = nil
                if entry.star then entry.star.Text = "☆" end
            end
            for _, item in ipairs(profile.favorites) do
                for _, entry in ipairs(actionIndex) do
                    if entry.star and entry.section == item.section and entry.label == item.label then
                        favorites[entry] = true
                        entry.star.Text = "★"
                        break
                    end
                end
            end
            if refreshFavorites then refreshFavorites() end
        end
        notify("Profile loaded: " .. name)
    end)

    button("Delete profile", function()
        local name = getName()
        if not name then return end
        local data = readProfiles()
        if not data then return end
        if data.profiles[name] == nil then notify("Profile not found"); return end
        data.profiles[name] = nil
        if writeProfiles(data) then notify("Profile deleted: " .. name) end
    end)

    button("List profiles", function()
        local data = readProfiles()
        if not data then return end
        local names = {}
        for name in pairs(data.profiles) do
            if validName(name) then table.insert(names, name) end
        end
        table.sort(names)
        notify(#names > 0 and table.concat(names, ", ") or "No profiles saved")
    end)
end
