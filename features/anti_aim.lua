-- Configuration only; no gameplay behavior is implemented.
-- Keys match attributes on Players.LocalPlayer.PlayerGui.TrustHub.
-- A future loader must connect the UI to a gameplay implementation.
return {
    Id = "anti_aim",
    Name = "Anti Aim",
    Tab = "Movement",
    Status = "ConfigurationOnly",
    Attributes = {
        AntiAimEnabled = false,
        AntiAimYawMode = "Static",
        AntiAimYawOffset = 180,
        AntiAimSpinSpeed = 90,
        AntiAimJitter = 45,
        AntiAimPitch = "None",
    },
}
