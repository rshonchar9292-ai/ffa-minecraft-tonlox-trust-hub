-- Client-side camera aiming for standard Player characters.
-- Does not fire weapons or modify projectile/hit reporting.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local nativeRaycast = workspace.Raycast
local Aim = {}
local defaults = {
    AimbotEnabled = false, AimbotFOV = 120, AimbotSmoothness = 5,
    AimbotPart = "Head", AimbotPriority = "Crosshair",
    AimbotActivationKey = "MouseButton2", AimbotActivationMode = "Hold",
    AimbotTeamCheck = true, AimbotWallCheck = true,
    AimbotShowFOV = false, AimbotMaxDistance = 500,
}
Aim.Attributes = defaults
local controllers = setmetatable({}, {__mode = "k"})

function Aim.Bind(gui)
    assert(RunService:IsClient(), "Aimbot.Bind must run on the client")
    assert(gui and gui:IsA("ScreenGui"), "Expected the TrustHub ScreenGui")
    if controllers[gui] then controllers[gui].Destroy() end
    local player = Players.LocalPlayer
    local connections = {}
    local stopped, held, latched, focused = false, false, false, true
    local renderName = "TrustHubAim_" .. HttpService:GenerateGUID(false)
    local function listen(signal, callback)
        table.insert(connections, signal:Connect(callback))
    end
    for key, value in pairs(defaults) do
        if gui:GetAttribute(key) == nil then gui:SetAttribute(key, value) end
    end
    local function read(key) return gui:GetAttribute(key) end
    local function number(key, lo, hi)
        local value = read(key)
        if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then
            value = defaults[key]
        end
        return math.clamp(value, lo, hi)
    end
    local function reset() held = false; latched = false end
    local keyCodes, mouseButtons = {}, {}
    for _, item in ipairs(Enum.KeyCode:GetEnumItems()) do keyCodes[item.Name] = item end
    for _, item in ipairs({Enum.UserInputType.MouseButton1, Enum.UserInputType.MouseButton2, Enum.UserInputType.MouseButton3}) do mouseButtons[item.Name] = item end
    local function physicallyHeld()
        local name = read("AimbotActivationKey")
        if mouseButtons[name] then return UIS:IsMouseButtonPressed(mouseButtons[name]) end
        if keyCodes[name] then return UIS:IsKeyDown(keyCodes[name]) end
        return false
    end
    local function matches(input)
        local name = read("AimbotActivationKey")
        return input.KeyCode.Name == name or input.UserInputType.Name == name
    end
    listen(UIS.InputBegan, function(input, processed)
        if (processed and input.UserInputType == Enum.UserInputType.Keyboard) or not focused or UIS:GetFocusedTextBox() or gui:GetAttribute("MenuOpen")
            or read("AimbotEnabled") ~= true then return end
        if matches(input) then
            held = true
            if read("AimbotActivationMode") == "Toggle" then latched = not latched end
        end
    end)
    listen(UIS.InputEnded, function(input) if matches(input) then held = false end end)
    listen(UIS.WindowFocusReleased, function() focused = false; reset() end)
    listen(UIS.WindowFocused, function() focused = true end)
    listen(player.CharacterAdded, reset)
    for _, key in ipairs({"AimbotEnabled", "AimbotActivationKey", "AimbotActivationMode", "MenuOpen"}) do
        listen(gui:GetAttributeChangedSignal(key), reset)
    end
    local overlay = Instance.new("ScreenGui")
    overlay.Name = "AimbotFOV"
    overlay.IgnoreGuiInset = true
    overlay.ResetOnSpawn = false
    overlay.DisplayOrder = gui.DisplayOrder + 1
    overlay.Parent = gui.Parent
    local circle = Instance.new("Frame")
    circle.BackgroundTransparency = 1
    circle.AnchorPoint = Vector2.new(0.5, 0.5)
    circle.Visible = false
    circle.Parent = overlay
    local rounded = Instance.new("UICorner")
    rounded.CornerRadius = UDim.new(0.5, 0)
    rounded.Parent = circle
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(139, 112, 255)
    stroke.Thickness = 1
    stroke.Transparency = 0.2
    stroke.Parent = circle
    local function finiteVector(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 1e8 and math.abs(v.Y) < 1e8 and math.abs(v.Z) < 1e8
    end
    local function targetPart(character)
        local name = read("AimbotPart")
        local part = type(name) == "string" and character:FindFirstChild(name) or nil
        -- R6 characters have Torso instead of UpperTorso.
        if not part and name == "UpperTorso" then part = character:FindFirstChild("Torso") end
        return part and part:IsA("BasePart") and part or nil
    end
    local function canSee(camera, character, position)
        if read("AimbotWallCheck") ~= true then return true end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local excluded = {camera}
        if player.Character then table.insert(excluded, player.Character) end
        params.FilterDescendantsInstances = excluded
        local hit = nativeRaycast(workspace, camera.CFrame.Position, position - camera.CFrame.Position, params)
        return not hit or hit.Instance:IsDescendantOf(character)
    end
    local function selectTarget(camera, center, radius)
        local best, bestScore = nil, math.huge
        for _, other in ipairs(Players:GetPlayers()) do
            if other == player then continue end
            if read("AimbotTeamCheck") == true and player.Team ~= nil and other.Team == player.Team
                and not player.Neutral and not other.Neutral then continue end
            local character = other.Character
            if not character or not character:IsDescendantOf(workspace) then continue end
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            local part = targetPart(character)
            if not humanoid or humanoid.Health <= 0 or not part then continue end
            local position = part.Position
            if not finiteVector(position) then continue end
            local distance = (position - camera.CFrame.Position).Magnitude
            if distance < 0.01 or distance > number("AimbotMaxDistance", 1, 15000) then continue end
            local projected, visible = camera:WorldToViewportPoint(position)
            if not visible or projected.Z <= 0 then continue end
            local screenDistance = (Vector2.new(projected.X, projected.Y) - center).Magnitude
            if screenDistance > radius or not canSee(camera, character, position) then continue end
            local priority = read("AimbotPriority")
            local score = priority == "Nearest" and distance
                or priority == "Lowest health" and humanoid.Health or screenDistance
            if score < bestScore then
                bestScore = score
                best = {part = part, character = character, humanoid = humanoid}
            end
        end
        return best
    end
    local function render(dt)
        if stopped then return end
        local camera = workspace.CurrentCamera
        local ownCharacter = player.Character
        local ownHumanoid = ownCharacter and ownCharacter:FindFirstChildOfClass("Humanoid")
        local enabled = focused and read("AimbotEnabled") == true
            and not gui:GetAttribute("MenuOpen") and not UIS:GetFocusedTextBox()
            and ownHumanoid ~= nil and ownHumanoid.Health > 0
        circle.Visible = enabled and camera ~= nil and read("AimbotShowFOV") == true
        if not camera or not enabled then reset(); return end
        local center = camera.ViewportSize * 0.5
        local radius = number("AimbotFOV", 10, 600)
        circle.Position = UDim2.fromOffset(center.X, center.Y)
        circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
        held = physicallyHeld()
        local activated = read("AimbotActivationMode") == "Toggle" and latched
            or read("AimbotActivationMode") ~= "Toggle" and held
        if not activated then return end
        local target = selectTarget(camera, center, radius)
        if not target or target.humanoid.Health <= 0
            or not target.part:IsDescendantOf(target.character) then return end
        local position = target.part.Position
        if not finiteVector(position) then return end
        local delta = position - camera.CFrame.Position
        if delta.Magnitude < 0.01 then return end
        local up = math.abs(delta.Unit:Dot(Vector3.yAxis)) > 0.999 and Vector3.zAxis or Vector3.yAxis
        local desired = CFrame.lookAt(camera.CFrame.Position, position, up)
        local smoothness = number("AimbotSmoothness", 1, 30)
        local alpha = 1 - math.exp(-math.clamp(dt, 0, 0.1) * 60 / smoothness)
        camera.CFrame = camera.CFrame:Lerp(desired, alpha)
    end
    local function stop()
        if stopped then return end
        stopped = true
        reset()
        RunService:UnbindFromRenderStep(renderName)
        for _, connection in ipairs(connections) do connection:Disconnect() end
        overlay:Destroy()
        controllers[gui] = nil
    end
    listen(gui.Destroying, stop)
    RunService:BindToRenderStep(renderName, Enum.RenderPriority.Camera.Value + 2, render)
    local controller = {Destroy = stop}
    controllers[gui] = controller
    return controller
end

return Aim
