# Milestone 7: the look — status

**State: built, the automated checks pass (23 spec files), and checked in
Roblox Studio through the Studio MCP server (2026-12-20).** The design is in
[M7_LOOK_DESIGN.md](M7_LOOK_DESIGN.md); the props' sources are in
[PROPS.md](PROPS.md).

**2026-12-21:** the six maps this page names were replaced by ten city maps
([CITY_MAPS_DESIGN.md](CITY_MAPS_DESIGN.md)); time of day, lamps and props
carry over to them.

Owner's choices (2026-12-20): Roblox-made heads only; the soldier replaces
the player's own avatar; time of day is part of the map vote; props from the
Creator Store, vetted.

## What was built

| Area | What | Where |
|---|---|---|
| Soldiers | Man or woman, 16 faces, 6 skin tones, 16 hairstyles, 6 facial hair options (beards, moustache), 11 expressions; all free. Players and bots spawn as soldiers in their team's uniform. Hair and beards never take a bullet. | `Shared/Cosmetics/Soldier`, `Server/Services/SoldierService`, `CareerService`, `SpawnService`, `BotService` |
| Soldier page | New SOLDIER page on the home screen: arrows for each row, Randomise, and a turning 3D preview playing the chosen expression. Saved with the profile. | `Client/UI/SoldierPanel`, `HomeScreen` |
| Time of day | Morning, midday, dusk and night for every map. The map vote offers a map plus a time (e.g. "Saltworks · Night"); each map still comes up at its own time 40% of the time. Lamps and lit props switch on at dusk and night. | `Server/Maps/TimeOfDay`, `MapService`, `MatchService` |
| Props | 17 vetted Creator Store models (cars, a box van, wrecks, street lights and lamps, lanterns, barriers, sandbags, dumpsters, barrels, pallets, tyres, cones, road-closed signs), scripts stripped. 22–37 placed on each map; cover props fall back to grey boxes if a model fails to load. | `assets/Props.rbxm`, `Server/Maps/MapKit`, each map |

## Checked in Studio (2026-12-20)

- Spawning: the player spawned with a dynamic head (face controls on), the
  chosen hair and the team uniform colours; the hair's handle cannot be hit.
- Bots: each bot showed a different random soldier (faces, hair, beards).
- Night on Vessen Quay: 15 prop lights on and 24 lamp heads glowing; the
  street lights light the walls and cobbles.
- Morning on Heliostat: low sun, blue sky; vans, cars, road-closed signs
  and cones stand on the ground.
- Soldier page: the preview shows the soldier with hair seated on the head.
  Tried: a tan man with a full beard and black hair, and a woman with braids.
  The page reports "Saved".
- A full match and vote: the vote offered "Frostline Yard · Midday",
  "Saltworks · Night" and "Dunemark · Night"; Saltworks won and loaded at
  night (clock 22:00).
- First person with long hair: the hair does not block the view.
- Old saves: a profile without a soldier, or with unknown values, loads as
  a valid look (unit-tested).
- Two preview bugs found and fixed on the way: the preview was copied
  before its head reached the client, and hair sat at the model's feet
  because the preview's parts are anchored before any weld runs.

## Not verified yet

- Real mouse clicks on the Soldier page's arrows (Studio's injected clicks
  do not reach the game; the page was driven through the save remote).
- A vote that keeps the same map at a new time (the relight path, which
  changes the lighting without rebuilding the map); the vote checked above
  loaded a different map.
- Frame rate on phones with the extra lights and props (KI-059).
