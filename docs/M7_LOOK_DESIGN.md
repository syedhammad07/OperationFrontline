# Milestone 7: the look (soldiers, time of day, props)

Owner's request (2026-12-20): real human soldiers, man or woman, with a face,
expressions, hair, beard or moustache (all free); maps with morning, day,
evening and night; lights everywhere; cars and props.

**GDD deviation, the owner's decision.** The GDD holds back art spending
until the retention gate passes. The owner chose to add Roblox-made heads
and free Creator Store props now. Nothing is bought and nothing is uploaded.
The props are third-party models; see `docs/PROPS.md` for each one's source.

## Soldiers

- **Look** (`Shared/Cosmetics/Soldier`): body (Man / Woman), face, skin
  tone, hair, facial hair and expression. Every option is free. The server
  only accepts keys from this table, never raw asset ids.
- **Faces:** Roblox-made dynamic heads only (creator: Roblox). Each one was
  measured in Studio at 1.16 × 1.18 × 1.17 studs, so every head is the same
  headshot target. A head with a built-in beard forces facial hair to None,
  so it never stacks with a beard accessory.
- **Body:** the same blocky body and fixed scales for every player
  (height, width, depth and head 1; body type and proportion 0). Hitboxes
  differ only in the head mesh. The uniform colours come from the equipped
  outfit, the head from the skin tone, plus the team armband as before.
- **Hair and beards never take a bullet.** Every accessory Handle on a
  player or bot has CanQuery, CanTouch and CanCollide off and is massless,
  so a shot through the hair reaches the Head (it used to count as a limb,
  KI-018).
- **Spawning:** `LoadCharacterWithHumanoidDescriptionAsync` with the
  description built from the look. The player's own Roblox avatar is not
  used in matches.
- **Bots:** a random look each life, built from a cached model per look.
- **Customise:** a SOLDIER page on the home screen, with a 3D preview the
  server builds (rate-limited). Option buttons show the item's catalogue
  thumbnail.
- **Profile:** `equipped.soldier`. When it is missing or holds an unknown
  key, that field falls back to the default, so no schema bump is needed.

## Time of day

- Four times: Morning, Day, Evening, Night (`Maps/TimeOfDay`).
- Each map keeps its tuned lighting for its own time (from its `clockTime`).
  The other times use a preset: sun height, sky and ambient colours,
  exposure and grade tint. The map keeps its own atmosphere density, clouds
  and weather.
- Night has a floor on ambient light and exposure, so enemies stay readable.
- Lamps and prop lights switch on in the evening and at night and off by
  day. Every light a map builds carries the `PropLight` attribute.
- **Vote:** each choice is a map plus a time ("Saltworks · Night"). The map
  id stays as it is, so career history and challenges are unchanged. The
  time is its own match attribute (`TimeOfDay`). The same map with a new
  time re-lights the map without rebuilding it.

## Props

- 17 free models from verified Creator Store creators. All scripts,
  sounds, seats and click detectors were stripped, and the parts are
  anchored. Stored in `assets/Props.rbxm` and mapped to `ServerStorage.Props`.
- `MapKit.prop(parent, name, position, yaw, scale)` clones one onto the map.
  Map specs also run in Lune against the same file, so the spawn-clearance
  test covers props.
- Lights stay cheap on phones: no shadows, range ≤ 24, a handful per area.
