# Operation: Frontline (working title)

A modern military multiplayer FPS for Roblox.

- Research report: https://claude.ai/artifact/NsmnaEfx7JbRkeN3WQpSst
- Game Design Document: https://claude.ai/artifact/8wYvHpv6B3F1xrdWCJvma8
- Tooling and setup: [docs/TOOLING.md](docs/TOOLING.md)
- Milestone 1 status and Studio checklist: [docs/M1_STATUS.md](docs/M1_STATUS.md)
- Milestone 2 status and Studio checklist: [docs/M2_STATUS.md](docs/M2_STATUS.md)
- Milestone 3 status and Studio checklist: [docs/M3_STATUS.md](docs/M3_STATUS.md)
- Milestone 4 status and Studio checklist: [docs/M4_STATUS.md](docs/M4_STATUS.md)
- Milestone 5 status (progression and customisation): [docs/M5_STATUS.md](docs/M5_STATUS.md)
- Milestone 6 status (home screen, settings, maps, look): [docs/M6_STATUS.md](docs/M6_STATUS.md)
- Known issues: [docs/KNOWN_ISSUES.md](docs/KNOWN_ISSUES.md)

## Controls

| Action | PC | Controller |
|---|---|---|
| Sprint / tactical sprint | Shift / double-tap Shift | Left stick click |
| Crouch (toggle) / slide while sprinting | C or Ctrl | B |
| Jump | Space | A |
| Weapon 1 / 2 / swap | 1 / 2 / mouse wheel | Y |
| Fire / aim down sights | Left / right mouse | R2 / L2 |
| Reload / fire mode | R / V | X / D-pad up |
| Scoreboard (hold) | Tab | — |
| Choose weapons and attachments for next spawn | B (also opens on death) | — |
| Menu (settings, customise, pause) | M | — |
| Roblox menu (frees the mouse) | Esc | Start |

## Two ways to play in Studio

- **Match (default):** you join on the home screen; press PLAY to spawn into Team Deathmatch on one of the six maps below, with bots filling empty slots. Progress and settings save only in a published place with Studio API access turned on; otherwise a red banner says it isn't saving.
- **Test range:** set the Workspace attribute `OF_TestRange` to `true` before pressing Play. You get the M1/M2 range with practice dummies and no match.

## Maps

| Map | Setting |
|---|---|
| Vessen Quay | Canal-side town under low cloud |
| Saltworks | Coastal desalination plant: evaporation ponds, pump hall, service tunnel |
| Heliostat | Solar power station at sunset; half the mirror rows tilt every 90 seconds, moving the open sightlines |
| Frostline Yard | Snowy rail yard, overcast, with falling snow |
| Lantern Row | Night market lit by lamps and neon signs |
| Dunemark | Walled desert outpost at dusk |

## Layout

| Folder | Becomes in Studio | Holds |
|---|---|---|
| `src/shared` | `ReplicatedStorage.Shared` | Code both sides use; pure logic is unit-tested |
| `src/server` | `ServerScriptService.Server` | Server-only systems (damage, matches, data) |
| `src/client` | `StarterPlayerScripts.Client` | Camera, input, weapons, UI |
| `tests` | not synced | Lune unit tests (`*.spec.luau`) |
| `scripts` | not synced | Developer scripts |

## Check everything

```
lune run scripts/check
```
