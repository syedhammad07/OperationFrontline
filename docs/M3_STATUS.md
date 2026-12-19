# Milestone 3: Multiplayer — status

**State: code complete; the automated checks pass; nothing has run in Roblox
Studio yet.** Like M1 and M2, M3 cannot close until its Studio checklist passes
([KNOWN_ISSUES.md](KNOWN_ISSUES.md), KI-001). M3 is built on M1 and M2 code
that has not run in Studio either.

GDD "done when": *twelve-player matches run start to finish with no server
errors; exploit tests on remotes fail as they should.*

| Half | Status | Evidence |
|---|---|---|
| Match rules, scoring, team balance, spawn choice, XP, levels, saved-profile rules | Met in unit tests | `lune run scripts/check`: 226 tests pass (Match 26, Progression 25) |
| Exploit tests on remotes | Met in unit tests for payload checks | `tests/RemoteValidation.spec.luau` (13): wrong types, NaN, huge numbers, extra pellets, bad weapon ids and vote numbers are refused. Rate limits and server-side refusals still need Studio (checklist 12) |
| Twelve-player matches start to finish with no server errors | Not yet run | Checklist 2–11 |

## What was built

| Area | Files | Tested by |
|---|---|---|
| Match clock: waiting → warm-up (15 s) → live (10 min) → results (20 s) → map vote (15 s) → next warm-up; ends early at 75 kills | `src/shared/Match/MatchState.luau`, `Modes/TeamDeathmatch.luau` | Match spec (26 tests, with the next three rows) |
| Team balance (join the smaller team) and how many bots each team needs | `src/shared/Match/TeamBalance.luau` | Match spec |
| Spawn choice: away from enemies, out of their sight, away from recent deaths, near teammates | `src/shared/Match/SpawnScoring.luau` | Match spec |
| Results: score, top three, win / loss / draw, XP breakdown | `src/shared/Match/Results.luau` | Match spec |
| Kill credit and assists (20+ damage in the last 10 s) | `src/shared/Progression/KillCredit.luau` | Progression spec |
| XP (kill 100, assist 50, headshot +25, win 500, 50 a minute) and levels to 100 | `src/shared/Progression/Xp.luau` | Progression spec |
| Saved profile: totals, last 20 matches, schema version, refuses corrupt or newer data | `src/shared/Progression/Profile.luau` | Progression spec |
| Session lock: one server writes a profile at a time; a late save can't put a released lock back | `src/shared/Progression/SessionLock.luau` | 9 tests (new, from the review) |
| Payload checks for every client message | `src/shared/Net/Validate.luau` | 13 tests |
| Shotgun pellets checked one by one on the server (fixes KI-013) | `src/shared/Combat/HitValidator.luau` | HitValidation spec |
| Health regeneration after 5 s without damage | `src/shared/Combat/Damage.luau`, `src/server/Services/HealthService.luau` | Damage spec (regen); the service needs Studio |
| One damage path for players and bots: friendly fire off, 1.5 s spawn protection (ends when you fire), each kill counted once | `src/server/Services/DamageService.luau` | Needs Studio |
| Teams Alpha and Bravo, rebalanced for each match | `src/server/Services/TeamService.luau` | Needs Studio |
| Spawning on the map's spawn points, 5 s respawn | `src/server/Services/SpawnService.luau` | Needs Studio |
| Bots fill empty slots (up to 6 a side), walk with pathfinding, react after 0.45 s and fire in bursts through the same damage checks | `src/server/Services/BotService.luau` | Needs Studio |
| Match service: phases, scoreboard data, kill feed, results, XP, map vote | `src/server/Services/MatchService.luau` | Needs Studio |
| Saving: retries with backoff, autosave every 3 min, saves at match end, on leave and on shutdown, a daily backup, and a banner when saving is off | `src/server/Services/ProgressionService.luau` | Lock rules unit-tested; the service needs a published place |
| Two grey-box maps: **Vessen Quay** (canal district, 468 parts) and **Saltworks** (coastal salt plant, 246 parts), each with 6 spawns a side | `src/server/Maps/` | `tests/Maps.spec.luau` (8): both build, 6 spawns a team, every spawn on ground and clear of walls. Walkability and balance need play tests |
| Six weapons: Warden M5, Vexa 9, Hammer LMG, Halberd .338, Breaker 12 and P9 Service | `src/shared/Weapons/Data/` | Weapons spec (16) |
| Match screens: timer and score bar, kill feed, respawn countdown, spawn-protection note, scoreboard (hold Tab), results, map vote, weapon picker (B, and on death), save-off banner | `src/client/UI/` | Needs Studio |

## Review fixes

An independent code review found nothing critical, one high-priority issue and five medium. Fixed:
- **Late save after release (high):** a match-end save still in flight when a player left could put the lock back after the release. Their next server then couldn't load them for 10 minutes, and that match's XP was lost. Saves for one player now run one at a time, nothing is written after the release, and a save only writes while the record still carries this server's lock (new SessionLock module, 9 tests).
- **Leaving during the first load:** the lock is now released when the load lands, and any finished match is applied first.
- **Failed release:** the release gets 6 attempts instead of 3, and logs if it still fails (KI-031).
- **Corrupt records:** a stored value that isn't a table is reported as unreadable, instead of being retried as a data store error.
- **Match loop:** one error no longer stops matches for good. Each tick and each phase change is protected and logged with a traceback.
- **Map votes:** rate limited (3 at once, then 1 a second); a repeated vote for the same map is ignored.
- **Timers:** the shutdown wait and the match loop use server time instead of `os.clock`. Shutdown also waits for saves already in flight.
- **Lock refresh:** autosave now runs for every loaded profile, changed or not, so a long idle session never looks like a crashed server.
- **Match screens:** they wait for the match state as long as it takes, instead of giving up after 15 s.

The reviewer then re-checked the rewritten save code. It confirmed the fix holds and found four more gaps, now fixed:
- A data store retry of a load or save can no longer leave the result of an earlier attempt behind.
- A profile still loading at shutdown is released when it lands, and shutdown waits for loads too.
- A player who leaves during a load retry gets one more attempt, so a finished match isn't dropped.

Accepted and logged: KI-026 to KI-034.

## Before the checklist

- **Saving** needs a published place: File → Publish to Roblox, then Game Settings → Security → Enable Studio Access to API Services. Unpublished, the game runs but shows a red "not being saved" banner. Publishing is your call; I haven't done it.
- **Max players:** set the place to 12 in Game Settings after publishing. Bots fill up to 6 a side.
- **Test range instead of a match:** set the Workspace attribute `OF_TestRange` to `true`.

## Studio checklist

1. Play (F5). Output shows `server ready` and `client ready` with no errors. You're on Alpha or Bravo, and 11 bots appear: 5 on your team, 6 on the other.
2. The top bar shows WARM-UP and counts down 15 s; then everyone respawns and the 10:00 match clock starts.
3. Kill an enemy bot: the kill feed shows it, your team's score goes up, and Tab shows your kill on the scoreboard. A headshot shows "· HS" after the weapon.
4. Shoot an ally bot: no damage. Shoot an enemy within 1.5 s of its spawn: no damage, unless it has fired.
5. Die: a 5 s countdown shows and the weapon picker opens. Choose Breaker 12; your next spawn has it. Each pellet that hits counts.
6. Take damage, then wait 5 s: health refills at 20 a second.
7. Spawns: you never spawn in an enemy's line of sight or on top of where someone just died, on either map.
8. Let a match end (75 kills or 10 minutes; to test faster, lower `scoreLimit` in `TeamDeathmatch.luau`, then put it back). The results screen shows the outcome, the top three and your XP.
9. The map vote shows both maps with live counts. Vote; the winning map loads, teams rebalance, and warm-up starts.
10. Test → Clients and Servers → start 2 players, then 4: teams stay balanced, a bot leaves when a player joins and comes back when one leaves.
11. Start 12 players if your PC manages it (otherwise as many as it can) and play one full match: no errors in the server Output.
12. Exploit checks, from a client's command bar during a match. Each should do nothing, with at most a rate-limit warning in the server Output:
    - `game.ReplicatedStorage.Remotes.Hit:FireServer(1e9, 1, workspace.Terrain, Vector3.new(0/0, 0, 0))`
    - `for i = 1, 50 do game.ReplicatedStorage.Remotes.MapVote:FireServer(i % 4) end`
    - `game.ReplicatedStorage.Remotes.ChooseWeapon:FireServer("Primary", "Admin_Gun")`
    - `game.ReplicatedStorage.Remotes.Fire:FireServer(1, Vector3.zero, table.create(50, Vector3.xAxis), 0)`
13. Saving (published place with API access only): finish a match, leave, rejoin. Your level and XP are kept, and no "not being saved" banner shows.
14. Test range: set `OF_TestRange`, then Play. You get the M2 range with dummies, and no match bar, scoreboard or bots.

## Still open for M3

| Item | Owner | Status |
|---|---|---|
| Studio checklist above | Claude, once Studio's MCP server is on; or you | Waiting |
| Publish the place and turn on API access (needed for saving) | You | Your decision |
| Movement speed and teleport checks (KI-004) | Claude | Moved to the M7 security pass |
| Automated tests for the server services (KI-026) | Claude | Needs Studio; plan in M7 |
| Deferred by design: kill cam, parties, skill-based matchmaking, the 2-minute join cutoff (KI-027), Domination and Free For All | Claude | Later milestones, per the GDD |
