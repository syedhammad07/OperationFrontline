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
- Milestone 7 status (soldiers, time of day, props): [docs/M7_STATUS.md](docs/M7_STATUS.md)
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

- **Match (default):** you join on the home screen; press PLAY to spawn into Team Deathmatch on one of the ten maps below, with bots filling empty slots. Progress and settings save only in a published place with Studio API access turned on; otherwise a red banner says it isn't saving.
- **Test range:** set the Workspace attribute `OF_TestRange` to `true` before pressing Play. You get the M1/M2 range with practice dummies and no match.

## Maps

Ten maps, each set in a real city's streets with an original 6v6 layout (design: [docs/CITY_MAPS_DESIGN.md](docs/CITY_MAPS_DESIGN.md)).

| Map | City | Setting |
|---|---|---|
| Shahi Chowk | Lahore | Walled City bazaar lanes, a clock-tower square and the old gate, at dusk |
| Morro Azul | Rio de Janeiro | Hillside favela on three terraces up to a football court, at midday |
| Khan al-Hareer | Aleppo | Vaulted souq lanes and a caravanserai courtyard, in the morning |
| Girni Lane | Mumbai | Chawl galleries, a market street and a local train at the platform, in monsoon haze |
| Old Clock Square | Prague | Cobbled lanes and arcades around a clock-tower square, at dusk |
| Iron Loop | Chicago | Streets under the elevated railway, its station and a parking garage, overcast |
| Paseo Azul | Havana | Seawall promenade, a columned arcade street and old cars, in the morning |
| Kitsune Alley | Tokyo | Lantern-lit bar alleys, a rail viaduct and a neon crossing, at night |
| Bab al-Nahas | Cairo | Lanes under wooden lattice bays, a market gate with minarets, a courtyard house, at midday |
| Rue des Escaliers | Montreal | Brick terraces with iron outdoor stairs, snowy back lanes and a church, at a snowy dusk |

Every map can come up in the morning, at midday, at dusk or at night: the map vote offers a map and a time together. Street lights and lamps switch on at dusk and night. Players build their soldier (man or woman, face, skin, hair, facial hair, expression) on the home screen's SOLDIER page.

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
