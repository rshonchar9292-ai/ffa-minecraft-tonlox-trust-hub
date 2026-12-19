-- TRUST HUB | UI only. Run on the client.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local previous = parent:FindFirstChild("TrustHub")
if previous then previous:Destroy() end

local config = {key = Enum.KeyCode.RightShift, animations = true}
local accent = Color3.fromRGB(139, 112, 255)
local colors = {bg = Color3.fromRGB(16, 18, 26), card = Color3.fromRGB(25, 28, 40),
    text = Color3.fromRGB(238, 240, 250), muted = Color3.fromRGB(144, 152, 176)}
local connections, activeTweens, accentObjects = {}, {}, {}
local alive, opened, capturing = true, true, false
local pendingFeatureBind = nil

local function make(kind, props, container)
    local object = Instance.new(kind)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = container
    return object
end
local function connect(signal, callback)
    local connection = signal:Connect(callback)
    table.insert(connections, connection)
    return connection
end
local function corner(object, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 10)}, object)
end
local function animate(object, props, duration)
    if activeTweens[object] then
        activeTweens[object]:Cancel()
        activeTweens[object] = nil
    end
    if not config.animations then
        for key, value in pairs(props) do object[key] = value end
        return
    end
    local tween = TweenService:Create(object,
        TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props)
    activeTweens[object] = tween
    tween:Play()
end
local function tint(object, property)
    accentObjects[object] = property
    object[property] = accent
end
local function label(container, text, position, size, fontSize, color)
    return make("TextLabel", {BackgroundTransparency = 1, Position = position, Size = size,
        Text = text, TextSize = fontSize or 14, Font = Enum.Font.Gotham,
        TextColor3 = color or colors.text, TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true}, container)
end
local function button(container, text, position, size)
    local object = make("TextButton", {Position = position, Size = size, Text = text,
        Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = colors.text,
        BackgroundColor3 = Color3.fromRGB(40, 44, 61), BorderSizePixel = 0,
        AutoButtonColor = false}, container)
    corner(object, 8)
    connect(object.MouseEnter, function()
        animate(object, {BackgroundColor3 = Color3.fromRGB(57, 61, 83)})
    end)
    connect(object.MouseLeave, function()
        animate(object, {BackgroundColor3 = Color3.fromRGB(40, 44, 61)})
    end)
    return object
end

local gui = make("ScreenGui", {Name = "TrustHub", ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 20}, parent)
local window = make("CanvasGroup", {Size = UDim2.fromOffset(650, 430),
    Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = colors.bg, BorderSizePixel = 0, GroupTransparency = 1}, gui)
corner(window, 16)
make("UIStroke", {Color = Color3.fromRGB(55, 60, 82), Thickness = 1}, window)
local scale = make("UIScale", {Scale = 1}, window)
local function fit()
    local size = gui.AbsoluteSize
    scale.Scale = math.min(1, math.max(0.1, (size.X - 24) / 650),
        math.max(0.1, (size.Y - 72) / 430))
end
connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
fit()

local logo = label(window, "TRUST", UDim2.fromOffset(24, 17), UDim2.fromOffset(150, 27), 23)
logo.Font = Enum.Font.GothamBold
tint(logo, "TextColor3")
label(window, "H U B  /  INTERFACE", UDim2.fromOffset(25, 46), UDim2.fromOffset(170, 20), 10, colors.muted)
label(window, "PERSONAL PANEL", UDim2.fromOffset(218, 25), UDim2.fromOffset(230, 22), 11, colors.muted)
local close = button(window, "X", UDim2.new(1, -50, 0, 20), UDim2.fromOffset(30, 30))
local sidebar = make("Frame", {Position = UDim2.fromOffset(16, 92),
    Size = UDim2.fromOffset(174, 240), BackgroundTransparency = 1}, window)
make("UIListLayout", {Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder}, sidebar)
local footer = label(window, "", UDim2.fromOffset(24, 382), UDim2.fromOffset(175, 30), 11, colors.muted)
local content = make("Frame", {Position = UDim2.fromOffset(212, 86),
    Size = UDim2.fromOffset(418, 324), BackgroundTransparency = 1}, window)
local tabs, selected = {}, "Combat"

local function card(page, title, description, y, height)
    local frame = make("Frame", {Position = UDim2.fromOffset(0, y),
        Size = UDim2.new(1, -6, 0, height or 82), BackgroundColor3 = colors.card, BorderSizePixel = 0}, page)
    corner(frame, 12)
    local heading = label(frame, title, UDim2.fromOffset(16, 12), UDim2.new(1, -32, 0, 23), 14)
    heading.Font = Enum.Font.GothamMedium
    label(frame, description, UDim2.fromOffset(16, 40), UDim2.new(1, -32, 0, 32), 12, colors.muted)
    return frame
end
local function selectTab(name)
    selected = name
    for tabName, tab in pairs(tabs) do
        local chosen = tabName == name
        tab.page.Visible = chosen
        animate(tab.button, {BackgroundColor3 = chosen and Color3.fromRGB(43, 38, 66) or colors.bg})
        animate(tab.title, {TextColor3 = chosen and accent or colors.muted})
        tab.indicator.Visible = chosen
    end
    local page = tabs[name].page
    page.Position = UDim2.fromOffset(0, 8)
    page.GroupTransparency = config.animations and 1 or 0
    animate(page, {Position = UDim2.fromOffset(0, 0), GroupTransparency = 0}, 0.24)
end

for index, name in ipairs({"Combat", "Visual", "Movement", "Settings"}) do
    local nav = make("TextButton", {Size = UDim2.new(1, 0, 0, 46), LayoutOrder = index,
        Text = "", BackgroundColor3 = colors.bg, BorderSizePixel = 0, AutoButtonColor = false}, sidebar)
    corner(nav, 10)
    local indicator = make("Frame", {Size = UDim2.fromOffset(3, 20),
        Position = UDim2.fromOffset(0, 13), BorderSizePixel = 0}, nav)
    corner(indicator, 2)
    tint(indicator, "BackgroundColor3")
    local title = label(nav, string.format("%02d   %s", index, name),
        UDim2.fromOffset(15, 0), UDim2.new(1, -20, 1, 0), 14)
    local page = make("CanvasGroup", {Name = name, Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1, Visible = false}, content)
    local heading = label(page, name, UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 32), 24)
    heading.Font = Enum.Font.GothamBold
    label(page, name == "Settings" and "Make the interface yours." or "LMB: toggle / RMB: settings / UI only.",
        UDim2.fromOffset(0, 36), UDim2.new(1, 0, 0, 24), 12, colors.muted)
    tabs[name] = {button = nav, title = title, indicator = indicator, page = page}
    connect(nav.Activated, function() selectTab(name) end)
end

-- These attributes hold menu state; gameplay modules are not connected.
local function section(name)
    local scroll = make("ScrollingFrame", {
        Name = "Controls", Position = UDim2.fromOffset(0, 76),
        Size = UDim2.new(1, 0, 1, -76), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 3, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, tabs[name].page)
    tint(scroll, "ScrollBarImageColor3")
    make("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, scroll)
    make("UIPadding", {PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 8)}, scroll)
    return scroll
end
local rowOrder = 0
local function row(container, title, description)
    rowOrder += 1
    local frame = make("Frame", {Size = UDim2.new(1, 0, 0, 76),
        BackgroundColor3 = colors.card, BorderSizePixel = 0, LayoutOrder = rowOrder}, container)
    corner(frame, 10)
    local heading = label(frame, title, UDim2.fromOffset(14, 10), UDim2.new(1, -162, 0, 22), 13)
    heading.Font = Enum.Font.GothamMedium
    label(frame, description, UDim2.fromOffset(14, 38), UDim2.new(1, -28, 0, 28), 11, colors.muted)
    return frame
end
local function toggle(container, key, title, description, initial)
    gui:SetAttribute(key, initial == true)
    local frame = row(container, title, description)
    local control = button(frame, "OFF", UDim2.new(1, -79, 0, 10), UDim2.fromOffset(65, 25))
    local function refresh()
        local enabled = gui:GetAttribute(key)
        control.Text = enabled and "ON" or "OFF"
        control.TextColor3 = enabled and accent or colors.muted
    end
    connect(control.Activated, function() gui:SetAttribute(key, not gui:GetAttribute(key)) end)
    connect(gui:GetAttributeChangedSignal(key), refresh)
    connect(logo:GetPropertyChangedSignal("TextColor3"), refresh)
    refresh()
    return frame, control
end
local function numberControl(container, key, title, description, initial, minimum, maximum, step)
    gui:SetAttribute(key, initial)
    local frame = row(container, title, description)
    local minus = button(frame, "-", UDim2.new(1, -139, 0, 10), UDim2.fromOffset(28, 25))
    local valueLabel = label(frame, tostring(initial), UDim2.new(1, -109, 0, 10), UDim2.fromOffset(61, 25), 12)
    valueLabel.TextXAlignment = Enum.TextXAlignment.Center
    local plus = button(frame, "+", UDim2.new(1, -42, 0, 10), UDim2.fromOffset(28, 25))
    local function change(direction)
        gui:SetAttribute(key, math.round(math.clamp(gui:GetAttribute(key) + direction * step, minimum, maximum) * 1000) / 1000)
    end
    connect(minus.Activated, function() change(-1) end)
    connect(plus.Activated, function() change(1) end)
    connect(gui:GetAttributeChangedSignal(key), function() valueLabel.Text = tostring(gui:GetAttribute(key)) end)
end
local function choice(container, key, title, description, options)
    local index = 1
    gui:SetAttribute(key, options[index])
    local frame = row(container, title, description)
    local control = button(frame, options[index], UDim2.new(1, -144, 0, 10), UDim2.fromOffset(130, 25))
    connect(control.Activated, function()
        index = index % #options + 1
        gui:SetAttribute(key, options[index])
        control.Text = options[index]
    end)
end
-- Every feature owns a collapsed settings panel, opened by right-click.
local function feature(container, key, title)
    rowOrder += 1
    local wrapper = make("Frame", {
        Name = title, Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        LayoutOrder = rowOrder,
    }, container)
    make("UIListLayout", {Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder}, wrapper)
    local header, switch = toggle(wrapper, key, title, (title == "Aimbot" or title == "Silent Aim") and "RMB: settings / see Module status" or "RMB: settings / gameplay module not connected")
    header.LayoutOrder = 0
    local hitArea = make("TextButton", {
        Name = "OpenSettings", Text = "", BackgroundTransparency = 1,
        Size = UDim2.new(1, -116, 1, 0), ZIndex = 2,
    }, header)
    local gear = button(header, "...", UDim2.new(1, -111, 0, 10), UDim2.fromOffset(26, 25))
    local panel = make("Frame", {
        Name = "Settings", Size = UDim2.new(1, 0, 0, 0),
        AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
        Visible = false, LayoutOrder = 1,
    }, wrapper)
    make("UIListLayout", {Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder}, panel)
    make("UIPadding", {PaddingLeft = UDim.new(0, 8)}, panel)
    local function flip()
        panel.Visible = not panel.Visible
        gear.Text = panel.Visible and "-" or "..."
    end
    connect(hitArea.MouseButton2Click, flip)
    connect(switch.MouseButton2Click, flip)
    connect(gear.MouseButton2Click, flip)
    connect(gear.Activated, flip)
    -- LMB on the feature name also toggles its enabled state.
    connect(hitArea.Activated, function() gui:SetAttribute(key, not gui:GetAttribute(key)) end)
    return panel
end
local function keyControl(container, key, title, initial)
    gui:SetAttribute(key, initial)
    local frame = row(container, title, "Click, then press a key or mouse button. Esc cancels.")
    local control = button(frame, initial, UDim2.new(1, -144, 0, 10), UDim2.fromOffset(130, 25))
    local function refresh() control.Text = gui:GetAttribute(key) end
    connect(control.Activated, function()
        if pendingFeatureBind then pendingFeatureBind.cancel() end
        capturing = false
        control.Text = "Press input..."
        pendingFeatureBind = {
            key = key,
            cancel = refresh,
        }
    end)
    connect(gui:GetAttributeChangedSignal(key), refresh)
end

local combat = section("Combat")
local aim = feature(combat, "AimbotEnabled", "Aimbot")
local aimStatus = row(aim, "Module status", "Waiting for the Aimbot module.")
numberControl(aim, "AimbotFOV", "FOV radius", "Selection radius / screen pixels.", 120, 10, 600, 10)
numberControl(aim, "AimbotSmoothness", "Smoothness", "Response smoothing / module setting.", 5, 1, 30, 1)
choice(aim, "AimbotPart", "Target part", "Click to cycle the preferred body part.", {"Head", "HumanoidRootPart", "UpperTorso"})
choice(aim, "AimbotPriority", "Priority", "Click to cycle target priority.", {"Crosshair", "Nearest", "Lowest health"})
keyControl(aim, "AimbotActivationKey", "Activation key", "MouseButton2")
choice(aim, "AimbotActivationMode", "Activation", "Hold or toggle the activation input.", {"Hold", "Toggle"})
toggle(aim, "AimbotTeamCheck", "Team check", "Skip players on your team.", true)
toggle(aim, "AimbotWallCheck", "Wall check", "Skip targets behind walls.", true)
toggle(aim, "AimbotShowFOV", "Show FOV", "Draw the selection circle when connected.")
numberControl(aim, "AimbotMaxDistance", "Max distance", "Maximum target distance / studs.", 500, 50, 2000, 50)

local silent = feature(combat, "SilentAimEnabled", "Silent Aim")
local silentStatus = row(silent, "Module status", "Waiting for the Silent Aim module.")
numberControl(silent, "SilentAimFOV", "FOV radius", "Selection radius / screen pixels.", 120, 10, 600, 10)
numberControl(silent, "SilentAimHitChance", "Hit chance", "Requested hit chance / percent.", 100, 0, 100, 5)
choice(silent, "SilentAimPart", "Target part", "Preferred body part.", {"Head", "HumanoidRootPart", "UpperTorso"})
choice(silent, "SilentAimPriority", "Priority", "Target selection priority.", {"Crosshair", "Nearest", "Lowest health"})
toggle(silent, "SilentAimTeamCheck", "Team check", "Skip players on your team.", true)
toggle(silent, "SilentAimWallCheck", "Wall check", "Skip targets behind walls.", true)
toggle(silent, "SilentAimShowFOV", "Show FOV", "Draw selection circle when connected.")
numberControl(silent, "SilentAimMaxDistance", "Max distance", "Maximum target distance / studs.", 500, 50, 2000, 50)

numberControl(silent, "SilentAimUpdateRate", "Target update rate", "Target searches per second.", 10, 5, 30, 1)

local movement = section("Movement")
local speed = feature(movement, "SpeedEnabled", "Speed")
numberControl(speed, "SpeedValue", "Speed value", "Requested speed / studs per second.", 16, 1, 100, 1)
local noclip = feature(movement, "NoclipEnabled", "Noclip")
row(noclip, "Module pending", "Collision logic has not been connected.")

local anti = feature(movement, "AntiAimEnabled", "Anti Aim")
choice(anti, "AntiAimYawMode", "Yaw mode", "Rotation preset / module pending.", {"Static", "Spin", "Jitter"})
numberControl(anti, "AntiAimYawOffset", "Yaw offset", "Requested yaw offset / degrees.", 180, -180, 180, 15)
numberControl(anti, "AntiAimSpinSpeed", "Spin speed", "Requested rotation / degrees per second.", 90, 0, 720, 15)
numberControl(anti, "AntiAimJitter", "Jitter angle", "Requested jitter / degrees.", 45, 0, 180, 5)
choice(anti, "AntiAimPitch", "Pitch", "Pitch preset / module pending.", {"None", "Up", "Down"})

local visual = section("Visual")
local swing = feature(visual, "SwingAnimationEnabled", "Swing Animation")
choice(swing, "SwingAnimationStyle", "Style", "Visual preset / animation module pending.", {"Classic", "Slash", "Stab", "Spin"})
numberControl(swing, "SwingAnimationDuration", "Duration", "Swing duration / seconds.", 0.35, 0.1, 1, 0.05)
numberControl(swing, "SwingAnimationStrength", "Strength", "Visual movement multiplier.", 1, 0.25, 2, 0.25)

local esp = feature(visual, "ESPEnabled", "ESP")
choice(esp, "ESPStyle", "ESP style", "Click to cycle drawing style.", {"Box", "Highlight", "Both"})
toggle(esp, "ESPNames", "Names", "Show player names.")
toggle(esp, "ESPHealth", "Health", "Show health information.")
toggle(esp, "ESPDistance", "Distance", "Show distance information.")
toggle(esp, "ESPTeamCheck", "Team check", "Skip teammates.")
numberControl(esp, "ESPMaxDistance", "Max distance", "Maximum display distance / studs.", 500, 50, 2000, 50)
local tracers = feature(visual, "TracersEnabled", "Tracers")
choice(tracers, "TracerOrigin", "Tracer origin", "Click to cycle line origin.", {"Bottom", "Center", "Top"})

local thirdPerson = feature(visual, "ThirdPersonEnabled", "Third Person")
numberControl(thirdPerson, "ThirdPersonDistance", "Camera distance", "Requested camera distance / studs.", 12, 2, 40, 1)
numberControl(thirdPerson, "ThirdPersonShoulder", "Shoulder offset", "Horizontal camera offset / studs.", 0, -5, 5, 0.5)
numberControl(thirdPerson, "ThirdPersonFOV", "Camera FOV", "Requested camera field of view / degrees.", 70, 40, 120, 5)
toggle(thirdPerson, "ThirdPersonCollisionCheck", "Collision check", "Avoid camera clipping when connected.")

local settings = tabs.Settings.page
local keyCard = card(settings, "Menu key", "Click the key, then press a keyboard key.", 76, 76)
local keyButton = button(keyCard, "", UDim2.new(1, -140, 0, 10), UDim2.fromOffset(128, 27))
local function refreshKey()
    keyButton.Text = capturing and "Press a key..." or config.key.Name
    footer.Text = config.key.Name .. "  /  toggle menu"
end
refreshKey()
connect(keyButton.Activated, function()
    if pendingFeatureBind then pendingFeatureBind.cancel(); pendingFeatureBind = nil end
    capturing = not capturing
    refreshKey()
end)

local animationCard = card(settings, "Animations", "Smooth transitions throughout the menu.", 162, 76)
local animationButton = button(animationCard, "ON", UDim2.new(1, -76, 0, 10), UDim2.fromOffset(64, 27))
connect(animationButton.Activated, function()
    config.animations = not config.animations
    animationButton.Text = config.animations and "ON" or "OFF"
    if not config.animations then
        for object, tween in pairs(activeTweens) do tween:Cancel(); activeTweens[object] = nil end
        window.GroupTransparency = opened and 0 or 1
        window.Position = UDim2.fromScale(0.5, opened and 0.5 or 0.53)
        tabs[selected].page.GroupTransparency = 0
        tabs[selected].page.Position = UDim2.fromOffset(0, 0)
    end
end)
local accentCard = card(settings, "Accent color", "", 248, 70)
for index, color in ipairs({Color3.fromRGB(139, 112, 255), Color3.fromRGB(65, 195, 235),
    Color3.fromRGB(80, 210, 160), Color3.fromRGB(245, 150, 95)}) do
    local swatch = make("TextButton", {Position = UDim2.fromOffset(16 + (index - 1) * 42, 40),
        Size = UDim2.fromOffset(30, 18), Text = "", BackgroundColor3 = color,
        BorderSizePixel = 0, AutoButtonColor = true}, accentCard)
    corner(swatch, 6)
    connect(swatch.Activated, function()
        accent = color
        for object, property in pairs(accentObjects) do animate(object, {[property] = color}) end
        selectTab(selected)
    end)
end

-- This button stays available on touch devices and when the menu is hidden.
local launcher = button(gui, "TRUST", UDim2.fromOffset(12, 12), UDim2.fromOffset(74, 32))
local visibilityVersion = 0
local function setOpen(value)
    opened = value
    gui:SetAttribute("MenuOpen", value)
    if pendingFeatureBind then pendingFeatureBind.cancel(); pendingFeatureBind = nil end
    capturing = false
    refreshKey()
    visibilityVersion += 1
    local version = visibilityVersion
    if value then window.Visible = true end
    animate(window, {GroupTransparency = value and 0 or 1,
        Position = UDim2.fromScale(0.5, value and 0.5 or 0.53)}, 0.24)
    if not value then
        task.delay(config.animations and 0.24 or 0, function()
            if alive and visibilityVersion == version and not opened then window.Visible = false end
        end)
    end
end
connect(close.Activated, function() setOpen(false) end)
connect(launcher.Activated, function() setOpen(not opened) end)
connect(UIS.InputBegan, function(input, processed)
    if UIS:GetFocusedTextBox() then return end
    if pendingFeatureBind then
        local pending = pendingFeatureBind
        if input.KeyCode == Enum.KeyCode.Escape then
            pendingFeatureBind = nil
            pending.cancel()
            return
        end
        if processed then return end
        local name
        if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
            name = input.KeyCode.Name
        elseif input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.MouseButton2
            or input.UserInputType == Enum.UserInputType.MouseButton3 then
            name = input.UserInputType.Name
        end
        if name then
            pendingFeatureBind = nil
            gui:SetAttribute(pending.key, name)
            pending.cancel()
        end
        return
    end
    if capturing then
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        if input.KeyCode == Enum.KeyCode.Escape then capturing = false; refreshKey(); return end
        if processed or input.KeyCode == Enum.KeyCode.Unknown then return end
        config.key = input.KeyCode
        capturing = false
        refreshKey()
        return
    end
    if not processed and input.KeyCode == config.key then setOpen(not opened) end
end)
connect(UIS.WindowFocusReleased, function()
    if pendingFeatureBind then pendingFeatureBind.cancel(); pendingFeatureBind = nil end
    capturing = false
    refreshKey()
end)
gui.Destroying:Connect(function()
    alive = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    for _, tween in pairs(activeTweens) do tween:Cancel() end
    table.clear(activeTweens)
end)
-- Studio installation: a sibling folder named features with an aimbot ModuleScript.
-- A separate loader can also call require(aimbotModule).Bind(gui).
gui:SetAttribute("AimbotModuleStatus", "MissingModule")
local folder = script.Parent and script.Parent:FindFirstChild("features")
local aimModule = folder and folder:FindFirstChild("aimbot")
local statusText
for _, child in ipairs(aimStatus:GetChildren()) do
    if child:IsA("TextLabel") and child.Text == "Waiting for the Aimbot module." then
        statusText = child
    end
end
if aimModule and aimModule:IsA("ModuleScript") then
    local ok, controller = pcall(function() return require(aimModule).Bind(gui) end)
    gui:SetAttribute("AimbotModuleStatus", ok and "Loaded" or "LoadError")
    if statusText then statusText.Text = ok and "Camera aiming loaded. Close menu to activate." or "Module failed to load; check Output." end
    if not ok then warn("Trust Hub Aimbot: " .. tostring(controller)) end
else
    if statusText then statusText.Text = "Module not installed. A loader or ModuleScript setup is required." end
end

local silentModule = folder and folder:FindFirstChild("silent_aim")
local silentStatusText
for _, child in ipairs(silentStatus:GetChildren()) do
    if child:IsA("TextLabel") and child.Text == "Waiting for the Silent Aim module." then silentStatusText = child end
end
gui:SetAttribute("SilentAimModuleStatus", "MissingModule")
if silentModule and silentModule:IsA("ModuleScript") then
    local ok, controller = pcall(function() return require(silentModule).Bind(gui) end)
    gui:SetAttribute("SilentAimModuleStatus", ok and "Loaded" or "LoadError")
    if silentStatusText then
        silentStatusText.Text = ok and "Loaded. Close menu to activate."
            or "Cannot load: executor APIs are required. Check Output."
    end
    if not ok then warn("Trust Hub Silent Aim: " .. tostring(controller)) end
elseif silentStatusText then
    silentStatusText.Text = "Module not installed. A compatible loader is required."
end

selectTab("Combat")
window.Position = UDim2.fromScale(0.5, 0.53)
setOpen(true)
