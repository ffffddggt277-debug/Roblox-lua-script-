section("Camera")

do
    local function camera()
        local current = Workspace.CurrentCamera
        if not current then notify("Camera is not ready") end
        return current
    end

    local fov = inputBox("Field of view (1-120)", "70")
    button("Set field of view", function()
        local n, current = extra.number(fov, 1, 120), camera()
        if n and current then
            extra.set("camera", current, "FieldOfView", n)
            notify("Field of view set")
        end
    end)

    button("Zoom camera in", function()
        local current = camera()
        if current then
            extra.set("camera", current, "FieldOfView", math.max(1, current.FieldOfView - 10))
            notify("Field of view decreased")
        end
    end)

    button("Zoom camera out", function()
        local current = camera()
        if current then
            extra.set("camera", current, "FieldOfView", math.min(120, current.FieldOfView + 10))
            notify("Field of view increased")
        end
    end)

    button("Restore camera field of view", function()
        extra.restore("camera")
        notify("Camera field of view restored")
    end)

    local maxZoom = inputBox("Maximum zoom (1-1000)", "128")
    button("Set maximum camera zoom", function()
        local n = extra.number(maxZoom, 1, 1000)
        if n then
            extra.set("zoom", player, "CameraMaxZoomDistance", n)
            notify("Maximum camera zoom changed")
        end
    end)

    button("Lock first person", function()
        extra.set("cameraMode", player, "CameraMode", Enum.CameraMode.LockFirstPerson)
        notify("First person requested")
    end)

    button("Allow third person", function()
        extra.set("cameraMode", player, "CameraMode", Enum.CameraMode.Classic)
        notify("Classic camera requested")
    end)

    button("Restore camera mode and zoom", function()
        extra.restore("zoom")
        extra.restore("cameraMode")
        notify("Camera settings restored")
    end)

    local offset = inputBox("Camera offset X, Y, Z", "0, 0, 0")
    button("Set character camera offset", function()
        local x, y, z = offset.Text:match("^%s*([^,]+),%s*([^,]+),%s*([^,]+)%s*$")
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if not x or not y or not z or x ~= x or y ~= y or z ~= z or math.abs(x) > 20 or math.abs(y) > 20 or math.abs(z) > 20 then
            notify("Enter X, Y, Z between -20 and 20")
            return
        end
        local humanoid = extra.humanoid()
        if humanoid then
            extra.set("cameraOffset", humanoid, "CameraOffset", Vector3.new(x, y, z))
            notify("Camera offset set")
        end
    end)

    button("Restore camera offset", function()
        extra.restore("cameraOffset")
        notify("Camera offset restored")
    end)

    connect(player.CharacterAdded, function() extra.restore("cameraOffset") end)
end
