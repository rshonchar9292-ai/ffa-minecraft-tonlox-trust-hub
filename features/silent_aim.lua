-- Uses the executor APIs from the supplied script; unavailable in standard Studio.
-- This adapter redirects Workspace:Raycast calls, not verified weapon-specific calls.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer
local nativeRaycast = workspace.Raycast
local Silent = {}
local active, installed = nil, false
local defaults = {
    SilentAimEnabled = false, SilentAimFOV = 120, SilentAimHitChance = 100,
    SilentAimPart = "Head", SilentAimPriority = "Crosshair",
    SilentAimTeamCheck = true, SilentAimWallCheck = true,
    SilentAimShowFOV = false, SilentAimMaxDistance = 500, SilentAimUpdateRate = 10,
}
Silent.Attributes = defaults
local function install()
    if installed then return end
    assert(type(hookmetamethod) == "function" and type(newcclosure) == "function"
        and type(getnamecallmethod) == "function", "Required executor APIs are unavailable")
    local original
    original = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
        local controller = active
        if controller and self == workspace and getnamecallmethod():lower() == "raycast" then
            local args = table.pack(...)
            -- Fail open: invalid targets or settings leave the original ray untouched.
            local ok, direction = pcall(controller.Redirect, args[1], args[2])
            if ok and direction then
                args[2] = direction
                return original(self, table.unpack(args, 1, args.n))
            end
        end
        return original(self, ...)
    end))
    installed = true
end
function Silent.Bind(gui)
    assert(RunService:IsClient(), "SilentAim.Bind must run on the client")
    assert(gui and gui:IsA("ScreenGui"), "Expected TrustHub ScreenGui")
    install()
    if active then active.Destroy() end
    for key, value in pairs(defaults) do
        if gui:GetAttribute(key) == nil then gui:SetAttribute(key, value) end
    end
    local connections, target, elapsed = {}, nil, 0
    local stopped, focused = false, true
    local random = Random.new()
    local function listen(signal, callback)
        table.insert(connections, signal:Connect(callback))
    end
    local function read(key) return gui:GetAttribute(key) end
    local function number(key, minimum, maximum)
        local value = read(key)
        if type(value) ~= "number" or value ~= value or math.abs(value) == math.huge then value = defaults[key] end
        return math.clamp(value, minimum, maximum)
    end
    local function finite(v)
        return v.X == v.X and v.Y == v.Y and v.Z == v.Z
            and math.abs(v.X) < 1e8 and math.abs(v.Y) < 1e8 and math.abs(v.Z) < 1e8
    end
    local function enabled()
        local character = player.Character
        local hum = character and character:FindFirstChildOfClass("Humanoid")
        return not stopped and focused and read("SilentAimEnabled") == true
            and not gui:GetAttribute("MenuOpen") and not UIS:GetFocusedTextBox()
            and hum ~= nil and hum.Health > 0
    end
    local function visible(origin, position, character)
        if read("SilentAimWallCheck") ~= true then return true end
        local params = RaycastParams.new()
        params.FilterType = Enum.RaycastFilterType.Exclude
        local excluded = {}
        if player.Character then table.insert(excluded, player.Character) end
        if workspace.CurrentCamera then table.insert(excluded, workspace.CurrentCamera) end
        params.FilterDescendantsInstances = excluded
        -- Calling the method directly avoids this module's __namecall hook.
        local hit = nativeRaycast(workspace, origin, position - origin, params)
        return not hit or hit.Instance:IsDescendantOf(character)
    end
    local function validate(candidate, camera, origin)
        if not candidate or candidate.player.Parent ~= Players
            or candidate.player.Character ~= candidate.character then return nil end
        local other, character, part = candidate.player, candidate.character, candidate.part
        if not character:IsDescendantOf(workspace) or not part:IsDescendantOf(character)
            or candidate.humanoid.Parent ~= character or candidate.humanoid.Health <= 0 then return nil end
        if read("SilentAimTeamCheck") == true and player.Team ~= nil and other.Team == player.Team
            and not player.Neutral and not other.Neutral then return nil end
        local position = part.Position
        if not finite(position) then return nil end
        local distance = (position - camera.CFrame.Position).Magnitude
        if distance < 0.01 or distance > number("SilentAimMaxDistance", 1, 15000) then return nil end
        local screen, onScreen = camera:WorldToViewportPoint(position)
        if not onScreen or screen.Z <= 0 then return nil end
        local screenDistance = (Vector2.new(screen.X, screen.Y) - camera.ViewportSize * 0.5).Magnitude
        if screenDistance > number("SilentAimFOV", 10, 600)
            or not visible(origin, position, character) then return nil end
        return position, distance, screenDistance
    end
    local function selectTarget(camera)
        local best, bestScore = nil, math.huge
        for _, other in ipairs(Players:GetPlayers()) do
            if other == player then continue end
            local character = other.Character
            if not character then continue end
            local hum = character:FindFirstChildOfClass("Humanoid")
            local name = read("SilentAimPart")
            local part = type(name) == "string" and character:FindFirstChild(name) or nil
            if not part and name == "UpperTorso" then part = character:FindFirstChild("Torso") end
            if not hum or not part or not part:IsA("BasePart") then continue end
            local candidate = {player = other, character = character, humanoid = hum, part = part}
            local position, distance, screenDistance = validate(candidate, camera, camera.CFrame.Position)
            if not position then continue end
            local priority = read("SilentAimPriority")
            local score = priority == "Nearest" and distance or priority == "Lowest health" and hum.Health or screenDistance
            if score < bestScore then best, bestScore = candidate, score end
        end
        return best
    end
    local overlay = Instance.new("ScreenGui")
    overlay.Name = "SilentAimFOV"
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
    stroke.Color = Color3.fromRGB(65, 195, 235)
    stroke.Transparency = 0.2
    stroke.Parent = circle
    local controller = {}
    function controller.Redirect(origin, direction)
        if not target or not enabled() or typeof(origin) ~= "Vector3"
            or typeof(direction) ~= "Vector3" or not finite(origin) or not finite(direction) then return nil end
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        -- Revalidate the cached target for each ray without rescanning players.
        local position = validate(target, camera, origin)
        if not position then target = nil; return nil end
        if random:NextNumber(0, 100) >= number("SilentAimHitChance", 0, 100) then return nil end
        local delta, length = position - origin, direction.Magnitude
        if delta.Magnitude < 0.01 or length < 0.01 then return nil end
        -- Preserve the supplied ray's origin, length, params and extra arguments.
        return delta.Unit * length
    end
    function controller.Destroy()
        if stopped then return end
        stopped = true
        target = nil
        if active == controller then active = nil end
        for _, connection in ipairs(connections) do connection:Disconnect() end
        overlay:Destroy()
        -- Leave the installed hook as a passthrough to avoid replacing later hooks.
    end
    for key in pairs(defaults) do
        listen(gui:GetAttributeChangedSignal(key), function() target = nil; elapsed = 0 end)
    end
    listen(gui:GetAttributeChangedSignal("MenuOpen"), function() target = nil; elapsed = 0 end)
    listen(UIS.WindowFocusReleased, function() focused = false; target = nil end)
    listen(UIS.WindowFocused, function() focused = true end)
    listen(player.CharacterAdded, function() target = nil; elapsed = 0 end)
    listen(Players.PlayerRemoving, function(other)
        if target and target.player == other then target = nil end
    end)
    listen(gui.Destroying, controller.Destroy)
    listen(RunService.Heartbeat, function(dt)
        local camera = workspace.CurrentCamera
        if not enabled() or not camera then
            target = nil; elapsed = 0; circle.Visible = false; return
        end
        local center, radius = camera.ViewportSize * 0.5, number("SilentAimFOV", 10, 600)
        circle.Visible = read("SilentAimShowFOV") == true
        circle.Position = UDim2.fromOffset(center.X, center.Y)
        circle.Size = UDim2.fromOffset(radius * 2, radius * 2)
        elapsed += dt
        local interval = 1 / number("SilentAimUpdateRate", 5, 30)
        if elapsed < interval then return end
        elapsed %= interval
        target = selectTarget(camera)
    end)
    active = controller
    return controller
end
return Silent
