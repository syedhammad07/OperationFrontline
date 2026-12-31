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
- Milestone 9 (60 guns, skins, outfits and headgear): [docs/M9_ARSENAL.md](docs/M9_ARSENAL.md)
- Look, guns, animation and menu overhaul, with before and after pictures: [docs/OVERHAUL_REPORT_2026-12-25.md](docs/OVERHAUL_REPORT_2026-12-25.md)
- Latest audit (6.5/10): [docs/AUDIT_2026-12-22_v2.md](docs/AUDIT_2026-12-22_v2.md)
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
| Choose weapons and attachments for next spawn | B (or LOADOUT in the lobby) | — |
| Menu (settings, customise, pause) | M | — |
| Roblox menu (frees the mouse) | Esc | Start |

## Two ways to play in Studio

- **Match (default):** you join on the home screen; press DEPLOY to spawn into a match on one of the thirteen maps below, with bots filling empty slots. Progress and settings save only in a published place with Studio API access turned on; otherwise a red banner says it isn't saving.
- **Test range:** set the Workspace attribute `OF_TestRange` to `true` before pressing Play. You get the M1/M2 range with practice dummies and no match.

## Modes, bots and rewards

- **Modes:** Team Deathmatch (first to 75, 6v6), Free For All (first to 25, 10 players), Domination (hold zones A, B and C, first to 150, 6v6) and Capture the Flag (first to 5, 6v6). After each match the group votes on where to go next: all 13 maps are on offer, each with a time of day and a mode drawn for that vote. Most votes wins, a tie is settled at random, and the vote (20 seconds) closes early once everyone has voted.
- **Bots** have three skill levels, mixed by the players' level and eased or stepped up with the score (`src/shared/Match/BotSkill.luau`).
- **Lobby:** you start there, and go back to it after every death (once the replay ends) and at every new match. Change guns or your soldier, then press DEPLOY. Each team starts on its own side of the map.
- **Guns and skins:** 60 guns in eight classes, two unlocked per level up to level 30, and 49 gun skins.
- **Career record:** kills, deaths, K/D, wins and the last match are saved and shown on the home screen. The Stats page (also under M in a match) and the Tab scoreboard show everyone's career K/D. Leaving mid-match keeps your kills and deaths but pays no XP; a match spent in the lobby is not recorded (`src/shared/Progression/CareerStats.luau`).
- **Sight colours:** dots and reticles come in five free colours and two bought with Merits (Customise > Sight colours).
- **City passport:** every win on a city map stamps that city on the Passport page, and winning there again adds another stamp. A win you stood still through gives none, and the Kill House has no stamp. All 12 cities unlock the Grand Tour skin for every gun (`src/shared/Progression/Passport.luau`).
- **Thank-you skin:** the second finished match gives the First Tour gun skin, with a card that asks for feedback. The skin never depends on a rating or a review.
- **Level skips** (Robux) are built but hidden until their developer products exist (`src/shared/Progression/LevelSkips.luau`). A skipped level pays Merits where it would have given a crate, so no random item is ever sold.
- **Daily missions:** three a day plus a first-win bonus, paid in Merits (`src/shared/Progression/Missions.luau`). Standing still earns nothing.
- **Knife, stick and bottle:** they lie about every map. E picks one up, F swaps between it and your gun, G drops it, and right mouse (LT, or THROW on a phone) throws it at an enemy: 60 damage for the knife, 45 for the bottle, 35 for the stick. The bottle breaks; the others fall where they hit and can be picked up again. Settings > Display > Throw picked-up items turns throwing off. The server decides every hit (`src/server/Services/MeleeService.luau`).
- **Things that break:** windows, bottles, pots and small furniture, and wooden crates and wardrobes that are cover until they have taken enough damage. The Kill House's doors open and can be shot down.
- **Phones and tablets** get on-screen buttons for everything (`src/client/UI/TouchControls.luau`).

## Maps

Thirteen maps: twelve set in a real city's streets, each with an original 6v6 layout (design: [docs/CITY_MAPS_DESIGN.md](docs/CITY_MAPS_DESIGN.md)), and one indoor training hall.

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
| Canal Dorato | Venice | A great canal with a covered bridge, a fish market, side canals and a campo under a bell tower, at dusk |
| Jade Harbour | Hong Kong | A tram street under bamboo scaffolds, a wet market, a neon night market and the harbour promenade, at night |
| Kill House | Training facility | A roofed close-quarters hall: a drill hall under a catwalk, cells, a brick corridor, a vehicle bay and a plywood maze, with doors that open |

Each city map has 4 to 8 buildings you can go into, with furniture, an upstairs and windows you can shoot through and break, in five floor plans. Most have roof terraces, and all but Morro Azul have two cellars joined by a tunnel.

Every city map can come up in the morning, at midday, at dusk or at night: the vote draws a time for each map. Street lights and lamps switch on at dusk and night. Players build their soldier (man or woman, face, skin, hair, facial hair, expression) on the home screen's SOLDIER page, and dress them in outfits and headgear earned from levels, challenges and free crates.

## View and death replay

Settings > Display has a first-person / third-person **view** choice (aiming down sights always goes to first person) and a **death replay** switch. After a death you see the last seconds from behind your killer; Space, A or a tap skips it.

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
