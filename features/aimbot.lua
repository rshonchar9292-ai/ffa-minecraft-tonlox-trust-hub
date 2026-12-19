-- Configuration only; no gameplay behavior is implemented.
-- Keys match attributes on Players.LocalPlayer.PlayerGui.TrustHub.
-- A future loader must connect the UI to a gameplay implementation.
return {
    Id = "aimbot",
    Name = "Aimbot",
    Tab = "Combat",
    Status = "ConfigurationOnly",
    Attributes = {
        AimbotEnabled = false,
        AimbotFOV = 120,
        AimbotSmoothness = 5,
        AimbotPart = "Head",
        AimbotPriority = "Crosshair",
        AimbotActivationKey = "MouseButton2",
        AimbotActivationMode = "Hold",
        AimbotTeamCheck = false,
        AimbotWallCheck = false,
        AimbotShowFOV = false,
        AimbotMaxDistance = 500,
    },
}
