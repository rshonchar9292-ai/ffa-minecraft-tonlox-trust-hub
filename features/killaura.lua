-- KillAura configuration. No attacks are implemented in this file.
-- Blocks are game-specific; do not interpret them as Roblox studs.
-- UI integration and the game's verified sword attack mechanism are pending.
return {
    Status = "NotConnected",
    Settings = {
        Enabled = false,
        RangeBlocks = 3,
        TargetPriority = "Nearest",
        ThroughWalls = false,
        TeamCheck = false,
        WeaponCheck = false,
        AttacksPerSecond = 8,
    },
    Requirements = {
        "Verified sword attack mechanism for the target game build",
        "Measured number of Roblox studs per block",
    },
}
