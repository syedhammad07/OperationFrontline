# Milestone 2: Shooting — status

**State: code complete; the automated half of "done when" is met; the Studio
half is not yet verified.** Like M1, M2 cannot close until its Studio checklist
passes ([KNOWN_ISSUES.md](KNOWN_ISSUES.md), KI-001).

GDD "done when": *automated tests pass for damage, falloff, fire rate and
reload; testers can hit targets reliably at 100 ms simulated ping.*

| Half | Status | Evidence |
|---|---|---|
| Automated tests for damage, falloff, fire rate and reload | Met | `lune run scripts/check`: 143 tests pass, including Damage 11, FireControl 21 and Weapons 13 |
| Hits at simulated ping | Met in simulation (0, 100 and 200 ms) | `tests/HitValidation.spec.luau`: clean hits on a target strafing at 22 studs/s are accepted at all three pings; hits 4 studs off are rejected; with rewind turned off the 200 ms shot fails |
| Testers hit targets reliably at 100 ms in Studio | Not yet run | Studio checklist below |

## What was built

| Area | Files | Tested by |
|---|---|---|
| Weapon data: bullet speed, range, recoil pattern, spread, aim zoom, burst and shell-by-shell reload fields, all validated | `src/shared/Weapons/` | 13 tests |
| Fire control: exact fire rate at any frame rate, Auto / Semi / Burst / Bolt / Pump, magazine + 1 chambered on a tactical reload, empty reload, shell-by-shell reload, cancel, server ammo check with lag tolerance | `src/shared/Combat/FireControl.luau` | 21 tests |
| Recoil: fixed, learnable pattern (upward climb plus a repeating sideways list), less when aiming or crouched, recovers after a pause | `src/shared/Combat/Recoil.luau` | 8 tests |
| Spread: hip cone grows with speed and in the air, shrinks when crouched, blends to the aiming cone; shots spread evenly over the cone | `src/shared/Combat/Spread.luau` | 7 tests |
| Bullet flight: muzzle velocity and gravity drop, path check | `src/shared/Combat/Ballistics.luau` | 5 tests |
| Server hit checks that rewind the target by the shooter's ping, and check the hit's height against the body part claimed | `src/shared/Combat/HitValidator.luau`, `PositionHistory.luau`, `HitZones.luau` | 29 tests |
| Server combat: draw check, per-weapon rate limit, origin check, ammo tracking, rewind, line of sight, damage by distance and body part, kill confirmation, tracer relay | `src/server/Services/CombatService.luau`, `TargetRegistry.luau` | Type check only; needs Studio |
| Practice dummies: three standing (25, 50 and 100 studs), one strafing at 22 studs/s; respawn after 3 s | `src/server/Maps/TargetDummies.luau` | Needs Studio |
| Client shooting: fires from the camera with spread, bullets stepped by raycasts each frame, instant hit markers, kill marker once the server confirms, other players' tracers | `src/client/Weapons/Shooting.luau`, `Projectiles.luau`, `Effects.luau` | Needs Studio |
| Aiming down sights (zoomed view with matching mouse sensitivity), camera recoil, visual kick, reload and fire-mode keys | `src/client/Weapons/WeaponController.luau`, `src/client/Camera/CameraController.luau`, `src/client/Input/InputController.luau` | Needs Studio |
| View model: sight lines up when aiming, kick, placeholder reload motion, muzzle point | `src/client/Weapons/ViewModel.luau`, `PlaceholderModels.luau` | Needs Studio |
| Grey-box HUD: crosshair sized to the real spread, magazine / reserve, fire mode, reload state, health, hit markers | `src/client/UI/Hud.luau` | Needs Studio |

## M1 review fixes included

- **Tactical sprint delay:** the longer sprint-to-fire delay is kept when the tactical sprint charge runs out mid-sprint (new test).
- **Ground flicker:** a 0.1 s grace window ignores one-frame "not on the ground" readings, unless the player jumped (3 new tests).
- **Equip spam:** the server no longer answers every spammed weapon-switch request, and logs a warning at most once every 10 s.
- **Respawn:** the server tells the client which weapon it holds after a respawn.
- **Mouse wheel:** one scroll can't flip weapons back and forth.
- **Death and respawn:** stance resets on death, and character references are swapped safely on respawn.
- **Draw time and camera:** the server enforces the time it takes to bring a weapon up, and the view model copes with a missing camera.

## M2 review fixes

A code review of M2 found six high-priority and five medium-priority issues, and nothing critical. Fixed, with tests first where the code is shared:
- **Server clock (H6):** shot times are Unix seconds, and the old check rejected values that large, so no shot would ever have counted.
- **Stale reports (H1):** a report can now be at most one ping (plus 0.1 s) old, instead of up to 1 s.
- **Rewind window (H2):** the server only looks back between half a ping and a full ping, plus the drawing delay. A hit 5.5 studs ahead of or behind a moving target is now rejected at 0, 100 and 200 ms.
- **Headshot claims (H3):** the client names the part it hit; if the hit's height doesn't fit that part, the server credits one zone lower.
- **Reloads (H4, M4):** a reload that already finished is kept when switching weapons, and the server now hears when sprinting cancels a reload.
- **Smaller fixes:** dead players' bullets in flight do no damage. Path and muzzle limits are tighter. A failed dummy spawn retries. Mouse sensitivity resets without a character.

The review's camera finding (H5) and the accepted items are logged as KI-017 and KI-022 to KI-025.

## Studio checklist

Simulated lag: File → Studio Settings → Network → Incoming Replication Lag = 0.1 (100 ms). Run each step at 0 and at 0.1. Run the hit steps once more at 0.2, for the GDD testing table.

1. Output shows `server ready` and `client ready`, and no `[CombatService] rejected` warnings appear in normal play.
2. Warden M5 on full auto empties 30 rounds in 2.4 s. A tactical reload (R with rounds left) takes 2.1 s and shows 31; an empty reload takes 2.7 s and shows 30.
3. V switches between AUTO and SEMI. The P9 fires once per click, at most 7.5 shots per second.
4. Right mouse aims: the sight lines up with the screen centre over 0.25 s, the view zooms, and the crosshair hides.
5. Holding fire makes the aim climb with a slight drift right. Letting go, it settles back.
6. Kill the standing dummies at 25, 50 and 100 studs:
   - Hit markers show (gold on the head), then a red kill marker.
   - Warden body kills take 4 hits at 25 and 50 studs and 5 at 100.
   - Dummies respawn after 3 s.
7. Hit the strafing dummy reliably at 0 and 100 ms of lag, with no rejections in Output.
8. With two players, each sees the other's tracers. Shots through the tower walls do no damage.
9. Sprinting cancels a reload, and so does switching weapons.
10. Death hides the weapon. After respawn, ammo is full and the rifle is out.
11. Slide: the camera tilts and comes back level. Then hold fire: the aim stays raised until recoil recovers (KI-017).
12. Reload, wait for it to finish, switch weapons twice, and fire: no ammo reset (review H4).

## Still open for M2

| Item | Owner | Status |
|---|---|---|
| Studio checklist above | Claude, once Studio's MCP server is on; or you | Waiting |
| Tune the rewind tolerances (`HitValidator.DEFAULT_TUNING`) from rejection logs | Claude | After the checklist |
| Penetration, shotgun pellets on the server, burst-rate check | Claude | Before the M4 weapons (KI-012 to KI-014) |

## Time log

| Work | Agent time | Notes |
|---|---|---|
| M2 code, tests, M1 review fixes, docs | about 45 minutes | Excludes Studio debugging; re-estimate after the checklist |
