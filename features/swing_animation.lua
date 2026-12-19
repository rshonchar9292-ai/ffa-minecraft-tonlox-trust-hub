-- Implementation shared by the feature runtime.
local Feature = {}
function Feature.Bind(gui, runtime)
    if not runtime then
        local folder = script and script.Parent
        local module = folder and folder:FindFirstChild("runtime")
        assert(module and module:IsA("ModuleScript"), "Install features/runtime as a ModuleScript or pass the runtime")
        runtime = require(module)
    end
    return runtime.BindFeature(gui, "swing_animation")
end
return Feature
