# Milestone 4: Content — status

**State: code complete; the automated checks pass; nothing has run in Roblox
Studio yet.** Like M1–M3, M4 cannot close until its Studio checklist passes
([KNOWN_ISSUES.md](KNOWN_ISSUES.md), KI-001).

**M4 runs ahead of the GDD's retention gate.** The GDD puts a retention test
with outside players between M3 and M4, and allows no spending on art, audio,
animation or ads until it passes. So everything here is grey box: placeholder
shapes, the handful of sounds bundled with every Roblox client, and Roblox's
built-in particle. Nothing was bought, downloaded or uploaded.

GDD "done when": *three maps pass a play test each; twelve weapons pass a
tuning review; attachments change handling measurably; every weapon has its
own sound.* Play tests and tuning reviews need people, so only the measurable
halves can be met here.

| Half | Status | Evidence |
|---|---|---|
| Three maps build, with safe spawns | Met in unit tests | `tests/Maps.spec.luau` (17): all three build, 6 spawns a team on solid ground and clear of walls; Heliostat's spawns stay clear of every mirror pose |
| Three maps pass a play test | Not yet run | Checklist 2–6 |
| Twelve weapons, times to kill match the GDD roster | Met in unit tests | `tests/Weapons.spec.luau` (20), `tests/Roster.spec.luau` (3) |
| Twelve weapons pass a tuning review | Not yet run | Needs play tests |
| Attachments change handling measurably | Met in unit tests | `tests/Attachments.spec.luau` (18): every allowed combination on every weapon builds a valid config (over 1,000 builds); caps hold |
| Every weapon has its own sound | Met in unit tests, as placeholders | `tests/Audio.spec.luau` (11): every weapon's pitch differs from every other by at least 0.05. How it actually sounds needs Studio (checklist 9) |

All checks: `lune run scripts/check` passes: formatting, linting, strict type
checks, 285 tests in 19 files, and the build.

## What was built

| Area | Files | Tested by |
|---|---|---|
| Six new weapons: KR7 (assault rifle), Ridgeback BR (3-round burst), Kestrel 45 (SMG), Marshal 14 (marksman), Raptor 12 (pump shotgun), Mag 44 (revolver). The roster is now 10 primaries and 2 secondaries | `src/shared/Weapons/Data/` | Weapons, Roster |
| Revolver and belt-fed LMG reload to exactly their capacity (no round in the chamber) | `WeaponConfig.luau`, `Combat/FireControl.luau` | FireControl (chamber rule) |
| Fire-rate check for burst weapons: allows a full burst at once, refills at the weapon's sustained rate, so lag jitter isn't refused but continuous in-burst fire is (closes KI-014) | `FireControl.serverBudget`, `Services/CombatService.luau` | FireControl (serverBudget) |
| Attachments: 6 slots (optic, muzzle, barrel, underbarrel, stock, magazine), 21 parts, up to 5 fitted, each stat change capped | `src/shared/Weapons/Attachments.luau` | Attachments |
| Choosing attachments: a checked, rate-limited remote; the server builds the fitted weapon on each spawn and uses it for every fire, reload and hit check; the client builds the same one for handling and the HUD | `Net/Validate.luau`, `Services/LoadoutService.luau`, `Weapons/WeaponController.luau` | RemoteValidation (15); the services need Studio |
| Attachment picker in the weapon menu (B): click a slot to cycle its options, with a stat comparison line | `src/client/UI/WeaponPicker.luau` | Needs Studio |
| **Heliostat**, the original map: a solar plant at sunset whose mirror rows tilt every 90 s, opening one set of lanes and closing the other (310 parts) | `src/server/Maps/Heliostat.luau`, `MapService.luau` | Maps (Heliostat mirrors) |
| Sound: every weapon has its own pitch and loudness by class; shots fade from three layers up close to a distant tail; suppressors drop the tail; footsteps by surface and stance, louder for enemies; landings; bullet impacts by surface; hit, headshot and kill sounds; button sounds | `src/shared/Audio/SoundBank.luau`, `src/client/Audio/AudioController.luau` | Audio (11); playback needs Studio |
| Announcements: match start, one minute left, lead taken or lost, victory or defeat, as a banner with a tone (no voice yet) | `src/client/UI/MatchHud.luau` | Needs Studio |
| Effects: impacts throw a puff coloured by surface (dust, sparks, splinters, glass, sand, water); flash hiders shrink the muzzle flash, suppressors all but remove it | `src/client/Weapons/Effects.luau` | Needs Studio |
| Each map has its own light and air: overcast afternoon (Vessen Quay), hazy coastal noon (Saltworks), desert sunset (Heliostat) | the map files, `MapService.luau` | Type checks; the look needs Studio |

## Review fixes

An independent code review found nothing critical or high-priority. It
confirmed the server builds every fitted weapon from attachment ids alone,
never from client stats; that a client can't change its own attachment
attributes on the server; and that magazine size, fire rate and damage all
come from the server's copy. Fixed:
- **Sounds dropped in firefights (medium):** each sound held one of the 32 voices for a fixed 3 s, so in a busy fight the cap was full and your own shots and hit sounds went silent. A voice is now freed when its sound ends, and world sounds (impacts, other people) can use only 24 of the 32, so your own shots and hit confirms always have room.
- **Ties announced DEFEAT to both teams (medium):** a tied match now announces DRAW.
- **Typos in weapon data:** a misspelt slot in a weapon's `blockedSlots` was silently ignored; it now fails the weapon check. The slot list lives in one place.
- **Heliostat:** the mirror list is built once per map instead of 15 times a second during a tilt, and a code comment that overstated the panel height is corrected (a jumping player can bump a flat panel but can't climb onto one).

Checked and left as they are:
- The Hammer LMG now reloads to 100, not 101, because a belt-fed gun has no round in the chamber. Intended.
- Free For All gets no victory or defeat tone; its result is on the results screen.
- Recoil, spread, aim speed and movement are still worked out on the client, as since M2. Attachments change them within capped limits but give the server nothing new to trust.

## Studio checklist

Before you start: the M3 checklist's "Before the checklist" notes still apply
(publishing for saves, 12 max players, `OF_TestRange` for the range).

1. Play (F5). Output shows `server ready` and `client ready` with no errors or warnings from `MapService`, `LoadoutService` or `AudioController`.
2. Each map: let the vote pick Vessen Quay, Saltworks and Heliostat in turn (or change the first map in `MapService.luau`). Each loads with its own lighting, and nobody spawns inside a wall.
3. Heliostat: watch the mirror field for 90 s. The rows in one group swing upright over 6 s while the others lie flat, then they swap. You can walk between upright panels and under flat ones without getting stuck.
4. Heliostat: stand where a mirror sweeps. The mirror never traps you or pushes you through the floor.
5. Heliostat: shoot through a gap between upright panels during a tilt. Note whether the hit counts (KI-035 says some may not during the 6 s swing).
6. On each map, play a few minutes against bots: no spot where bots get stuck for good, and no part of the map out of bounds.
7. Weapons: press B, pick each new weapon in turn and fire a magazine. The Ridgeback fires 3-round bursts; the Raptor 12 throws 8 pellets; the Mag 44 holds 6 and reloads to 6, not 7; the Hammer reloads to 100.
8. Attachments: in the B menu, fit a Suppressor, an Extended Mag and a 4x Scope on the KR7. The stat line changes; after respawning, the magazine holds 39, aiming zooms further and is slower, and the muzzle flash is nearly gone.
9. Sound: fire every weapon. Each sounds different. A bot firing far away sounds duller and quieter than up close; a suppressed weapon is quieter with no tail. Footsteps sound different on sand and concrete, and enemy bots' steps are louder than your team's. Landing from the tower makes a thud.
10. Announcements: MATCH START at the start, ONE MINUTE LEFT, WE HAVE THE LEAD / WE LOST THE LEAD as the score changes, and VICTORY or DEFEAT at the end.
11. Impacts: shoot sand, concrete and metal. The puff's colour changes; metal throws bright sparks.
12. Exploit checks, from a client's command bar. Each should do nothing, with at most a rate-limit warning in the server Output:
    - `game.ReplicatedStorage.Remotes.ChooseAttachments:FireServer("KR7", table.create(6, "Suppressor"))`
    - `game.ReplicatedStorage.Remotes.ChooseAttachments:FireServer("KR7", {"Scope8x"})` (an 8x scope doesn't fit a rifle)
    - `for i = 1, 30 do game.ReplicatedStorage.Remotes.ChooseAttachments:FireServer("KR7", {}) end`
    - With the KR7 chosen and no attachments fitted on it, respawn, and before firing run `game.Players.LocalPlayer:SetAttribute("AttActive_KR7", "ExtendedMag")`. Your HUD now shows 39 rounds, but the server's copy still holds 30: fire the whole magazine and the server refuses the shots after the 30th (the HUD snaps back to 0).
13. Burst fire under lag: File → Studio Settings → Network → Incoming Replication Lag = 0.2 (200 ms). Hold fire with the Ridgeback for 10 s; no server warnings about refused shots.

## Still open for M4

| Item | Owner | Status |
|---|---|---|
| Studio checklist above | Claude, once Studio's MCP server is on; or you | Waiting |
| Weapon names (all fictional) need your sign-off before any art | You | GDD decision "Weapon names before M4" |
| Real sounds, models, animations and map art | — | Blocked by the retention gate, by design |
| Play tests of the three maps, tuning review of the twelve weapons | Testers | After the retention gate |
| Known issues added in M4 | Claude | KI-035 onward in [KNOWN_ISSUES.md](KNOWN_ISSUES.md) |
