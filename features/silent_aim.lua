-- Configuration only; no gameplay behavior is implemented.
-- Keys match attributes on Players.LocalPlayer.PlayerGui.TrustHub.
-- A future loader must connect the UI to a gameplay implementation.
return {
    Id = "silent_aim",
    Name = "Silent Aim",
    Tab = "Combat",
    Status = "ConfigurationOnly",
    Attributes = {
        SilentAimEnabled = false,
        SilentAimFOV = 120,
        SilentAimHitChance = 100,
        SilentAimPart = "Head",
        SilentAimPriority = "Crosshair",
        SilentAimTeamCheck = false,
        SilentAimWallCheck = false,
        SilentAimShowFOV = false,
        SilentAimMaxDistance = 500,
    },
}
