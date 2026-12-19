# Trust Hub

Run `loader.lua` in a compatible client environment. The loader requires `loadstring` and HTTP support; Silent Aim also requires the executor APIs supplied in the original snippet.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/rshonchar9292-ai/ffa-minecraft-tonlox-trust-hub/main/loader.lua"))()
```

The loader fetches source revision `47b6353b8648a9ab55ff315e9494717414c9de45`, compiles all files before replacing the menu, and reports each module's load status separately. Re-running the same loader reuses cached modules and destroys the previous menu's controllers.

- RightShift: open/close the menu. Change this in Settings.
- LMB on a feature: toggle it. RMB or the ... button: settings.
- Every feature starts disabled.
- Close the menu to activate Aimbot or Silent Aim. Aimbot defaults to holding RMB.
- Team and wall checks default to enabled for Aimbot and Silent Aim.

## Implementations and limits

- Speed changes the local Humanoid WalkSpeed; Noclip changes local character collisions. The game/server may override either.
- ESP draws character boxes/highlights, names, health and distance. Tracers draw lines from the chosen screen origin. Both support standard Player characters.
- Third Person offsets the standard camera, includes collision checking and restores FOV/local transparency on disable. A custom Counter Blox camera may overwrite it.
- Swing Animation animates a standard equipped Tool Grip with Classic, Slash, Stab and Spin presets. Custom weapon/viewmodel systems are not supported without adaptation.
- Anti Aim implements local yaw rotation and, when available, a standard Neck joint pose. No server hitbox desynchronization or effectiveness against other players is claimed.
- Aimbot rotates the camera; it does not fire a weapon.
- Silent Aim uses the user's broad Workspace Raycast interception. It is not scoped to verified Counter Blox weapon casts and can affect other raycasts. Unsupported hook APIs produce LoadError.

Cleanup restores owned character properties on disable/unload and removes overlays/connections. Silent Aim leaves its installed hook as an inactive passthrough rather than overwriting hooks installed later.

## Validation

Source/settings consistency and GitHub readback checked. No Luau compiler or connected Roblox Studio was available. Nothing has been run or verified in Counter Blox. Loaded means initialization succeeded, not that gameplay compatibility has been established.
