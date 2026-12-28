# M8 plan: surfaces, sound, Kill House, melee, destruction

Written 2026-12-28 after reading the code and looking at Iron Loop and a wall
of test materials in Studio. Nothing here replaces a working system.

## What the audit found

| Area | Today | Cause |
|---|---|---|
| Walls | Flat, plastic-looking | `Finish` turns every wall into SmoothPlastic, the soft plaster included |
| Window frames | Loud, stretched wood grain | White paint on the Wood material |
| Cars | No number plates, mirrors, rims or bumpers | One mesh with four trim parts |
| Footsteps | One sound at seven pitches, never varied | One bundled recording |
| Surroundings | A shot indoors sounds like one in the street; walls muffle nothing | No reverb, no occlusion |
| Mixing | Nothing stops many loud sounds adding up | No limiter |
| Slides, ricochets, doors, pickups | Silent | Not built |
| Maps | Twelve cities, none of them roofed | - |
| Close combat | Guns only | Not built |
| Breakables | Windows and small loose things | Solid things never break; doors do not exist |

## What gets built, in order

1. **Surfaces.** `Finish` keeps Roblox's soft plaster and concrete, paints
   light timber smooth, and leaves rough stone on the ground only. New
   `CarDetail` (plates, mirrors, rims, bumpers, lamps) and `StreetDetail`
   (road cracks, patches, drain covers, poles, litter), both within the part
   limit.
2. **Sound.** Recorded steps per surface, three or more takes each, never the
   same one twice running; slides, ricochets, varied impacts, doors, pickups,
   melee. `Mixer` puts guns and the world through a compressor and a reverb
   that follows the room the listener is in; walls muffle what is behind them.
3. **Kill House.** Thirteenth map: a roofed training hall. Passes the same
   checks as the cities, plus: sealed roof, lit inside at all four times of day.
4. **Pickups and melee.** Combat knife, glass bottle and wooden stick, all
   picked up; one at a time, F swaps it with the gun, G drops it. Kept out of the gun registry, which
   feeds unlocks, attachments and saved profiles.
5. **Destruction.** Wooden crates break after enough damage; bottles and
   panels break at once. Doors in the Kill House open, close and break.
6. **Animation.** Swings, holds, pick up and drop in both views.
   The prompt ("E Pick up combat knife") is drawn by `Client/UI/PromptHud`: a
   key on a keyboard or gamepad, a button to tap on a phone. Its anchor sits
   above the item, because Roblox only offers prompts for what is on screen.
7. **Checks.** Full suite, playtests on several maps, two clients, scores.

## Rules the new systems follow

- The server decides every hit: the client sends "I swung, this way", and the
  server checks rate, range, angle, line of sight and `DamageService`.
- One owner per pickup: the server claims it before doing anything else, and
  only gives it to someone who can see it, so nothing is taken through a wall.
- Damage (100 health): knife 55 a hit, 100 from behind; stick 40; bottle 45
  and then it is gone. All need contact range, so guns stay ahead.
- Melee kills never enter the per-gun tallies that are saved.
- Solid things break on the server only, so a shooter never sees a gap the
  server still blocks. Spawn sight lines are tested with them already broken.
- Sounds: only the Pro Sound Effects library that Roblox licenses, and sounds
  bundled with Roblox. The Half-Life and Counter-Strike rips in the Creator
  Store are not used.
- Textures: Roblox's own materials. The one good free pack is by a creator
  Roblox has not verified, so it is not used.

## Risks

- **Memory and phones:** no new always-running server scripts; street detail
  stays under the part limit per map.
- **Bots and doors:** a closed door must not trap them; doors open for anyone
  who walks up.
- **Saved profiles:** a bad entry switches saving off for that player (KI-029).
