-- Configuration only; no gameplay behavior is implemented.
-- Keys match attributes on Players.LocalPlayer.PlayerGui.TrustHub.
-- A future loader must connect the UI to a gameplay implementation.
return {
    Id = "third_person",
    Name = "Third Person",
    Tab = "Visual",
    Status = "ConfigurationOnly",
    Attributes = {
        ThirdPersonEnabled = false,
        ThirdPersonDistance = 12,
        ThirdPersonShoulder = 0,
        ThirdPersonFOV = 70,
        ThirdPersonCollisionCheck = false,
    },
}
