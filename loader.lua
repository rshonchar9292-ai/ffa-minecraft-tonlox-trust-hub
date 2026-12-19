-- TRUST HUB loader. Downloads the fixed source revision below.
local REVISION = "47b6353b8648a9ab55ff315e9494717414c9de45"
local BASE = "https://raw.githubusercontent.com/rshonchar9292-ai/ffa-minecraft-tonlox-trust-hub/" .. REVISION .. "/"
assert(type(loadstring) == "function", "This loader requires a client environment with loadstring and HTTP support")

local environment = _G
if type(getgenv) == "function" then
    local ok, result = pcall(getgenv)
    if ok and type(result) == "table" then environment = result end
end
local cacheKey = "TrustHubModules_" .. REVISION
local cache = environment[cacheKey]
local entries = {
    {"aimbot", "Aimbot", "AimbotEnabled"},
    {"silent_aim", "SilentAim", "SilentAimEnabled"},
    {"speed", "Speed", "SpeedEnabled"},
    {"noclip", "Noclip", "NoclipEnabled"},
    {"anti_aim", "AntiAim", "AntiAimEnabled"},
    {"third_person", "ThirdPerson", "ThirdPersonEnabled"},
    {"swing_animation", "SwingAnimation", "SwingAnimationEnabled"},
    {"esp", "ESP", "ESPEnabled"},
    {"tracers", "Tracers", "TracersEnabled"},
}
if not cache then
    local function download(path)
        local ok, source = pcall(function() return game:HttpGet(BASE .. path) end)
        assert(ok and type(source) == "string" and #source > 0, "Cannot download " .. path .. ": " .. tostring(source))
        local chunk, message = loadstring(source, "@" .. path)
        assert(chunk, "Cannot compile " .. path .. ": " .. tostring(message))
        return chunk
    end
    -- Download and compile every file before replacing an existing menu.
    local uiChunk = download("ui.lua")
    local runtimeChunk = download("features/runtime.lua")
    local chunks = {}
    for _, entry in ipairs(entries) do chunks[entry[1]] = download("features/" .. entry[1] .. ".lua") end
    local runtime = runtimeChunk()
    assert(type(runtime) == "table" and type(runtime.BindFeature) == "function", "Invalid runtime")
    local modules = {}
    for _, entry in ipairs(entries) do
        local module = chunks[entry[1]]()
        assert(type(module) == "table" and type(module.Bind) == "function", "Invalid module: " .. entry[1])
        modules[entry[1]] = module
    end
    cache = {ui = uiChunk, runtime = runtime, modules = modules}
    environment[cacheKey] = cache
end
local gui = cache.ui()
assert(typeof(gui) == "Instance" and gui:IsA("ScreenGui"), "UI did not return a ScreenGui")
gui:SetAttribute("SourceRevision", REVISION)
for _, entry in ipairs(entries) do
    local ok, controller = pcall(cache.modules[entry[1]].Bind, gui, cache.runtime)
    gui:SetAttribute(entry[2] .. "ModuleStatus", ok and "Loaded" or "LoadError")
    if not ok then
        gui:SetAttribute(entry[3], false)
        warn("Trust Hub " .. entry[1] .. ": " .. tostring(controller))
    end
end
return gui
