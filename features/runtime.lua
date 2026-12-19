-- Standard Roblox client implementations. Counter Blox compatibility is unverified.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Http = game:GetService("HttpService")
local Local = Players.LocalPlayer
local nativeRaycast = workspace.Raycast
local Runtime = {}
local sessions = setmetatable({}, {__mode = "k"})
local constructors = {}
local function make(kind, props, parent)
    local x = Instance.new(kind)
    for k, v in pairs(props) do x[k] = v end
    x.Parent = parent
    return x
end
local function context(gui, id, status)
    local c = {gui = gui, stopped = false, connections = {}, cleanups = {}}
    function c:on(signal, fn)
        local conn = signal:Connect(fn)
        table.insert(self.connections, conn)
        return conn
    end
    function c:defer(fn) table.insert(self.cleanups, fn) end
    function c:read(key) return gui:GetAttribute(key) end
    function c:enabled(key) return self:read(key) == true end
    function c:defaults(values)
        for k, v in pairs(values) do if gui:GetAttribute(k) == nil then gui:SetAttribute(k, v) end end
    end
    function c:number(key, fallback, lo, hi)
        local v = self:read(key)
        if type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then v = fallback end
        return math.clamp(v, lo, hi)
    end
    function c.Destroy()
        if c.stopped then return end
        c.stopped = true
        for _, conn in ipairs(c.connections) do conn:Disconnect() end
        for i = #c.cleanups, 1, -1 do pcall(c.cleanups[i]) end
        local set = sessions[gui]
        if set and set[id] == c then set[id] = nil end
    end
    function c:guard(fn)
        return function(...)
            if c.stopped then return end
            local ok, err = pcall(fn, ...)
            if not ok then
                c.Destroy()
                gui:SetAttribute(status, "RuntimeError")
                warn("Trust Hub " .. id .. ": " .. tostring(err))
            end
        end
    end
    function c:render(fn, priority)
        local key = "TrustHub_" .. Http:GenerateGUID(false)
        Run:BindToRenderStep(key, priority or Enum.RenderPriority.Camera.Value + 3, self:guard(fn))
        self:defer(function() Run:UnbindFromRenderStep(key) end)
    end
    c:on(gui.Destroying, c.Destroy)
    return c
end
local function body()
    local char = Local.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then return nil end
    return char, hum, root
end
local function restoreProperty(object, key, original, last)
    if object and object.Parent and object[key] == last then object[key] = original end
end

constructors.speed = function(c)
    c:defaults({SpeedEnabled = false, SpeedValue = 16})
    local current, original, last
    local function restore()
        if current then restoreProperty(current, "WalkSpeed", original, last) end
        current = nil
    end
    c:defer(restore)
    c:on(Run.PreSimulation, c:guard(function()
        local _, hum = body()
        if not c:enabled("SpeedEnabled") or hum ~= current then restore() end
        if not c:enabled("SpeedEnabled") or not hum then return end
        if not current then current, original = hum, hum.WalkSpeed end
        last = c:number("SpeedValue", 16, 1, 100)
        hum.WalkSpeed = last
    end))
end

constructors.noclip = function(c)
    c:defaults({NoclipEnabled = false})
    local character, added
    local parts, saved = {}, {}
    local function restore()
        for part, value in pairs(saved) do restoreProperty(part, "CanCollide", value, false) end
        table.clear(saved)
    end
    local function track(char)
        restore()
        if added then added:Disconnect(); added = nil end
        character = char
        table.clear(parts)
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then parts[part] = true end end
        added = c:on(char.DescendantAdded, function(part) if part:IsA("BasePart") then parts[part] = true end end)
    end
    c:defer(restore)
    c:on(Run.PreSimulation, c:guard(function()
        if character ~= Local.Character then track(Local.Character) end
        if not c:enabled("NoclipEnabled") then restore(); return end
        for part in pairs(parts) do
            if not part:IsDescendantOf(character) then
                if saved[part] ~= nil then restoreProperty(part, "CanCollide", saved[part], false) end
                parts[part] = nil; saved[part] = nil
            else
                if saved[part] == nil then saved[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
    end))
end

constructors.anti_aim = function(c)
    c:defaults({AntiAimEnabled = false, AntiAimYawMode = "Static", AntiAimYawOffset = 180,
        AntiAimSpinSpeed = 90, AntiAimJitter = 45, AntiAimPitch = "None"})
    local current, oldRotate, neck, oldNeck, baseYaw
    local age = 0
    local function restore()
        if current then restoreProperty(current, "AutoRotate", oldRotate, false) end
        if neck and neck.Parent then neck.Transform = oldNeck end
        current, neck = nil, nil
        age = 0
    end
    c:defer(restore)
    c:render(function(dt)
        local char, hum, root = body()
        if not c:enabled("AntiAimEnabled") or hum ~= current then restore() end
        if not c:enabled("AntiAimEnabled") or not hum then return end
        if not current then
            current, oldRotate = hum, hum.AutoRotate
            local _, yaw = root.CFrame:ToOrientation()
            baseYaw = yaw
            local upper = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
            local joint = upper and upper:FindFirstChild("Neck")
            if joint and joint:IsA("Motor6D") then neck, oldNeck = joint, joint.Transform end
        end
        hum.AutoRotate = false
        age += math.clamp(dt, 0, 0.1)
        local yaw = baseYaw + math.rad(c:number("AntiAimYawOffset", 180, -180, 180))
        local mode = c:read("AntiAimYawMode")
        if mode == "Spin" then yaw += math.rad(age * c:number("AntiAimSpinSpeed", 90, 0, 720))
        elseif mode == "Jitter" then yaw += math.rad(c:number("AntiAimJitter", 45, 0, 180)) * (math.floor(age * 10) % 2 == 0 and 1 or -1) end
        root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
        if neck and neck.Parent then
            local pitch = c:read("AntiAimPitch")
            neck.Transform = oldNeck * CFrame.Angles(math.rad(pitch == "Up" and -50 or pitch == "Down" and 50 or 0), 0, 0)
        end
    end)
end

constructors.third_person = function(c)
    c:defaults({ThirdPersonEnabled = false, ThirdPersonDistance = 12, ThirdPersonShoulder = 0,
        ThirdPersonFOV = 70, ThirdPersonCollisionCheck = true})
    local camera, oldFov, lastFov, lastCharacter, partAdded
    local savedParts, characterParts = {}, {}
    local function restore()
        if camera then restoreProperty(camera, "FieldOfView", oldFov, lastFov) end
        for part, value in pairs(savedParts) do restoreProperty(part, "LocalTransparencyModifier", value, 0) end
        table.clear(savedParts)
        camera, lastCharacter = nil, nil
        if partAdded then partAdded:Disconnect(); partAdded = nil end
        table.clear(characterParts)
    end
    c:defer(restore)
    c:render(function()
        local char, _, root = body()
        local now = workspace.CurrentCamera
        if not c:enabled("ThirdPersonEnabled") or camera ~= now or lastCharacter ~= char or not char then restore() end
        if not c:enabled("ThirdPersonEnabled") or not now or not char then return end
        if not camera then
            camera, oldFov, lastCharacter = now, now.FieldOfView, char
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then characterParts[part] = true end
            end
            partAdded = c:on(char.DescendantAdded, function(part)
                if part:IsA("BasePart") then characterParts[part] = true end
            end)
        end
        local head = char:FindFirstChild("Head")
        local focus = head and head:IsA("BasePart") and head.Position or root.Position + Vector3.new(0, 2, 0)
        local look, right = camera.CFrame.LookVector, camera.CFrame.RightVector
        local desired = focus - look * c:number("ThirdPersonDistance", 12, 2, 40)
            + right * c:number("ThirdPersonShoulder", 0, -5, 5)
        if c:enabled("ThirdPersonCollisionCheck") then
            local params = RaycastParams.new()
            params.FilterType = Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances = {char, camera}
            local hit = nativeRaycast(workspace, focus, desired - focus, params)
            if hit then desired = hit.Position + hit.Normal * 0.3 end
        end
        camera.CFrame = CFrame.lookAt(desired, desired + look)
        camera.Focus = CFrame.new(focus)
        lastFov = c:number("ThirdPersonFOV", 70, 40, 120)
        camera.FieldOfView = lastFov
        for part in pairs(characterParts) do
            if part:IsDescendantOf(char) then
                if savedParts[part] == nil then savedParts[part] = part.LocalTransparencyModifier end
                part.LocalTransparencyModifier = 0
            else
                if savedParts[part] ~= nil then restoreProperty(part, "LocalTransparencyModifier", savedParts[part], 0) end
                savedParts[part], characterParts[part] = nil, nil
            end
        end
        for part in pairs(savedParts) do if not part:IsDescendantOf(char) then savedParts[part] = nil end end
    end, Enum.RenderPriority.Camera.Value + 1)
end

constructors.swing_animation = function(c)
    c:defaults({SwingAnimationEnabled = false, SwingAnimationStyle = "Classic",
        SwingAnimationDuration = 0.35, SwingAnimationStrength = 1})
    local tool, activation, grip, age
    local function restore()
        if tool and tool.Parent and grip then tool.Grip = grip end
        age = nil
    end
    local function detach()
        restore()
        if activation then activation:Disconnect(); activation = nil end
        tool, grip = nil, nil
    end
    c:defer(detach)
    c:render(function(dt)
        local char = Local.Character
        local nextTool = char and char:FindFirstChildOfClass("Tool")
        if nextTool ~= tool then
            detach()
            tool = nextTool
            if tool then
                grip = tool.Grip
                activation = c:on(tool.Activated, function()
                    if c:enabled("SwingAnimationEnabled") and not c:enabled("MenuOpen") then age = 0 end
                end)
            end
        end
        if not c:enabled("SwingAnimationEnabled") then restore(); return end
        if not tool or age == nil then return end
        age += dt
        local t = age / c:number("SwingAnimationDuration", 0.35, 0.1, 1)
        if t >= 1 then restore(); return end
        local a = math.sin(t * math.pi) * c:number("SwingAnimationStrength", 1, 0.25, 2)
        local style, offset = c:read("SwingAnimationStyle"), CFrame.identity
        if style == "Slash" then offset = CFrame.Angles(0, math.rad(65 * a), math.rad(-85 * a))
        elseif style == "Stab" then offset = CFrame.new(0, 0, -0.8 * a)
        elseif style == "Spin" then offset = CFrame.Angles(math.rad(15 * a), 0, t * math.pi * 2)
        else offset = CFrame.Angles(math.rad(-75 * a), math.rad(25 * a), math.rad(-25 * a)) end
        tool.Grip = grip * offset
    end)
end

local function overlay(c, mode)
    local esp = mode == "esp"
    c:defaults({ESPEnabled = false, ESPStyle = "Box", ESPNames = false, ESPHealth = false,
        ESPDistance = false, ESPTeamCheck = false, ESPMaxDistance = 500,
        TracersEnabled = false, TracerOrigin = "Bottom", TracerMaxDistance = 500, TracerTeamCheck = true})
    local gui = make("ScreenGui", {Name = "TrustHub_" .. mode, IgnoreGuiInset = true,
        ResetOnSpawn = false, DisplayOrder = c.gui.DisplayOrder + 1}, c.gui.Parent)
    local entries = {}
    local function remove(player)
        local e = entries[player]
        if not e then return end
        e.box:Destroy(); e.line:Destroy(); if e.highlight then e.highlight:Destroy() end
        entries[player] = nil
    end
    c:defer(function()
        for player in pairs(entries) do remove(player) end
        gui:Destroy()
    end)
    c:on(Players.PlayerRemoving, remove)
    local function get(player)
        local e = entries[player]
        if e then return e end
        local color = Color3.fromRGB(245, 105, 125)
        local box = make("Frame", {BackgroundTransparency = 1, Visible = false}, gui)
        make("UIStroke", {Color = color, Thickness = 1.3}, box)
        local text = make("TextLabel", {BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0, -34), AnchorPoint = Vector2.new(0.5, 0),
            Size = UDim2.fromOffset(240, 32), TextColor3 = Color3.new(1, 1, 1),
            TextStrokeTransparency = 0.35, Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true}, box)
        local line = make("Frame", {BorderSizePixel = 0, BackgroundColor3 = color,
            AnchorPoint = Vector2.new(0.5, 0.5), Visible = false}, gui)
        local highlight = esp and make("Highlight", {Enabled = false, FillColor = color, FillTransparency = 0.7,
            OutlineColor = color, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop}, workspace)
        e = {box = box, text = text, line = line, highlight = highlight}
        entries[player] = e
        return e
    end
    local elapsed = 0
    c:render(function(dt)
        elapsed += dt
        if elapsed < 1 / 30 then return end
        elapsed %= 1 / 30
        for _, e in pairs(entries) do e.box.Visible = false; e.line.Visible = false; if e.highlight then e.highlight.Enabled = false end end
        if not c:enabled(esp and "ESPEnabled" or "TracersEnabled") then return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        for _, other in ipairs(Players:GetPlayers()) do
            if other == Local then continue end
            local teamCheck = c:enabled(esp and "ESPTeamCheck" or "TracerTeamCheck")
            if teamCheck and Local.Team ~= nil and other.Team == Local.Team and not Local.Neutral and not other.Neutral then continue end
            local char = other.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if not char or not char:IsDescendantOf(workspace) or not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then continue end
            local distance = (root.Position - camera.CFrame.Position).Magnitude
            if distance > c:number(esp and "ESPMaxDistance" or "TracerMaxDistance", 500, 50, 2000) then continue end
            local e = get(other)
            local projected, visible = camera:WorldToViewportPoint(root.Position)
            if esp then
                local style = c:read("ESPStyle")
                e.highlight.Adornee = char
                e.highlight.Enabled = style == "Highlight" or style == "Both"
                if not visible or projected.Z <= 0 then continue end
                local cf, size = char:GetBoundingBox()
                local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
                local valid = true
                for _, x in ipairs({-1, 1}) do for _, y in ipairs({-1, 1}) do for _, z in ipairs({-1, 1}) do
                    local p = camera:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(x * size.X, y * size.Y, z * size.Z) * 0.5))
                    if p.Z <= 0 then valid = false end
                    minX, minY, maxX, maxY = math.min(minX, p.X), math.min(minY, p.Y), math.max(maxX, p.X), math.max(maxY, p.Y)
                end end end
                if not valid then continue end
                e.box.Position, e.box.Size = UDim2.fromOffset(minX, minY), UDim2.fromOffset(maxX - minX, maxY - minY)
                e.box.Visible = true
                e.box:FindFirstChildOfClass("UIStroke").Enabled = style == "Box" or style == "Both"
                local info = {}
                if c:enabled("ESPNames") then table.insert(info, other.DisplayName) end
                if c:enabled("ESPHealth") then table.insert(info, tostring(math.ceil(hum.Health)) .. " HP") end
                if c:enabled("ESPDistance") then table.insert(info, tostring(math.floor(distance)) .. " studs") end
                e.text.Text = table.concat(info, " | ")
            elseif visible and projected.Z > 0 then
                local view, origin = camera.ViewportSize, c:read("TracerOrigin")
                local from = Vector2.new(view.X * 0.5, origin == "Top" and 0 or origin == "Center" and view.Y * 0.5 or view.Y)
                local to = Vector2.new(projected.X, projected.Y)
                local delta = to - from
                e.line.Position = UDim2.fromOffset((from.X + to.X) * 0.5, (from.Y + to.Y) * 0.5)
                e.line.Size = UDim2.fromOffset(delta.Magnitude, 1)
                e.line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
                e.line.Visible = true
            end
        end
    end)
end
constructors.esp = function(c) overlay(c, "esp") end
constructors.tracers = function(c) overlay(c, "tracers") end
local statuses = {speed = "SpeedModuleStatus", noclip = "NoclipModuleStatus", anti_aim = "AntiAimModuleStatus",
    third_person = "ThirdPersonModuleStatus", swing_animation = "SwingAnimationModuleStatus",
    esp = "ESPModuleStatus", tracers = "TracersModuleStatus"}
function Runtime.BindFeature(gui, id)
    assert(Run:IsClient(), "Client runtime required")
    assert(constructors[id], "Unknown feature: " .. tostring(id))
    local set = sessions[gui]
    if not set then set = {}; sessions[gui] = set end
    if set[id] then set[id].Destroy() end
    local c = context(gui, id, statuses[id])
    set[id] = c
    local ok, err = pcall(constructors[id], c)
    if not ok then c.Destroy(); error(err) end
    gui:SetAttribute(statuses[id], "Loaded")
    return c
end
return Runtime
