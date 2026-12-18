# Milestone 1: Foundation — status

**State: code complete, not yet verified in Roblox Studio.** M1 cannot close
until the Studio checklist below passes and the frame rate is measured on test
devices (see [KNOWN_ISSUES.md](KNOWN_ISSUES.md), KI-001).

GDD "done when": *a player can move, sprint, slide and switch between two
placeholder weapons at the frame-rate targets on the test devices.*

## What was built

| Area | Files | Tested by |
|---|---|---|
| Movement rules: walk 16, crouch 8, sprint 22, tactical sprint 26 (3 s, 6 s recharge), slide 30→14 over 0.7 s (1 s cooldown, fire in last 0.3 s), jump 3.5 studs (0.4 s cooldown), 0.25 s landing slow, sprint-to-fire delay, weapon weight | `src/shared/Movement/` | 20 unit tests, incl. same results at 30 and 120 fps |
| Movement on the character: WalkSpeed, jump override, slide steering lock, landing detection | `src/client/Movement/MovementController.luau` | Type check only; needs Studio |
| Input: PC keys and controller buttons, crouch toggle, weapon keys 1 / 2 / mouse wheel / Y | `src/client/Input/InputController.luau` | Type check only; needs Studio |
| First-person camera: field of view 70 (60–100), eased crouch height, speed-scaled bob, 4° slide roll, landing dip | `src/client/Camera/`, `src/shared/Camera/`, `src/shared/Math/Spring.luau` | 11 unit tests (springs, field of view); effects need Studio |
| Weapon framework: weapons as validated data files, two placeholder weapons (Warden M5, P9 Service), loadout with draw times | `src/shared/Weapons/` | 28 unit tests, incl. GDD time-to-kill numbers |
| Weapon switching: client predicts, server owns the result, sequenced replies; rate-limited remote | `src/client/Weapons/`, `src/server/Services/LoadoutService.luau`, `src/shared/Net/` | 6 rate-limiter tests; remote needs Studio |
| Grey-box view model: arms and weapon from plain blocks, sway, sprint and tactical-sprint poses, draw motion | `src/client/Weapons/ViewModel.luau`, `PlaceholderModels.luau` | Needs Studio |
| Test range: sprint lane with 10-stud markers, jump boxes 2–5 studs, 20-stud tower, ramp, cover, targets at 25–200 studs | `src/server/Maps/TestRange.luau` | Needs Studio |
| Type checking of all code against Roblox's API | `types/roblox.d.luau`, `scripts/check.luau` | Proven to catch a misspelled Roblox API |

## Studio checklist

Run with `rojo serve` connected, or let Claude drive it through the Studio MCP server.

1. Output shows `server ready` and `client ready` with no errors.
2. Walking settles at 16 studs/s (rifle) and 16.8 (pistol).
3. Shift sprints at 22; double-tap Shift gives tactical sprint at 26 for 3 s, then normal sprint; it cannot restart for 6 s.
4. C while sprinting slides about 15 studs down the lane, camera rolls slightly, then crouches; a second slide within 1 s is refused.
5. Space clears the 2- and 3-stud boxes but not the 4- and 5-stud ones; holding Space cannot hop faster than every 0.4 s.
6. Dropping from the tower dips the camera, and the player is briefly slowed on landing.
7. Keys 1 and 2 and the mouse wheel switch weapons; the draw takes about 0.6 s (rifle) and 0.35 s (pistol).
8. Two players: each sees the other's `EquippedWeapon` attribute change when they switch.
9. Frame rate (Shift+F5 in a play session) on each test device; record the numbers below.

## Still open for M1

| Item (from the GDD) | Owner | Status |
|---|---|---|
| Studio checklist above | Claude, once the MCP server is on | Waiting |
| Frame rate, memory and network on the five test devices | You (devices) | Not started |
| Server Authority movement trial | Claude, in Studio | Not started |
| Mesh and texture limits | Claude | Partly done: 20,000 triangles per mesh confirmed; texture maximum conflicting (KI-009) |
| Time log, so dates can be estimated | Claude | Below |

## Time log

| Work | Agent time | Notes |
|---|---|---|
| M1 code and tests (about 2,600 lines incl. tests) | about 20 minutes | Excludes Studio debugging, which usually takes longer than writing the code. Re-estimate after the checklist runs. |
