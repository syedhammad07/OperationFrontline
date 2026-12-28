# Milestone 9: arsenal and cosmetics (2026-12-28)

60 guns instead of 20, and skins with patterns and materials, outfits with their
own rigs, and headgear. Pictures are in [arsenal_2026-12-28](arsenal_2026-12-28).
Nothing was uploaded: every look is parts and built-in Roblox materials.

## Guns

Five new guns in each of the eight classes. The number is the player level that
unlocks it: two guns a level from 2 to 30. The first 20 guns keep the levels
they had, so nobody loses one.

| Class | Guns | Unlock level |
|---|---|---|
| Assault rifle | 10 | Warden M5 (1), Corsair C8 (7), Moray 74 (7), KR-7 (10), Pennant A2 (13), Tribune 762 (17), Harrier .300 (17), Kite B9 (18), Atlas 6.8 (22), Falchion F7 (25) |
| Burst rifle | 6 | Ridgeback BR (6), Cadence 4 (8), Volley 5 (19), Duet 2 (20), Sabre 3 (23), Rapier BR (29) |
| SMG | 8 | Vexa 9 (2), Tansy 40 (2), Kestrel 45 (4), Wisp PDW (11), Cicada 10 (16), Barrow 9 (22), Asp 5.7 (24), Drumlin .45 (27) |
| Marksman rifle | 7 | Pilgrim .30 (6), Marshal 14 (8), Condor SR (12), Drover 44 (15), Scout 7 (21), Ranger 6.5 (26), Vesper BP (28) |
| Sniper rifle | 7 | Heron 308 (4), Halberd .338 (12), Whisper 300 (18), Bastion 50 (19), Talon 7 (24), Halyard .416 (28), Scythe 50 (30) |
| Shotgun | 8 | Breaker 12 (3), Mauler 8 (9), Twinbore 10 (13), Sawtooth 20 (14), Raptor 12 (16), Tandem 12 (21), Coachman 12 (25), Cyclone 12 (30) |
| Light machine gun | 6 | Rampart 5.56 (5), Paxton 08 (11), Hammer LMG (14), Goliath 7.62 (23), Bulwark 8 (27), Torrent 6 (29) |
| Sidearm | 8 | P9 Service (1), Pike .45 (3), Mag-44 (5), Hornet MP (9), Gavel .357 (10), Quill 7 (15), Colossus 50 (20), Trident 9 (26) |

- **Balance:** the tests fail if any gun is at least as good as another of its
  class in every way. A gun early in the list is simpler to use, not weaker.
- **Early unlock:** 300 Merits per level, at most 6,000.
- **Where things are:** numbers in `src/shared/Weapons/Data`, one file a gun;
  shapes in `src/client/Weapons/Models*.luau`, one file per group of classes.

## Skins (48)

A skin has three colours and may have a *finish* (`Shared/Cosmetics/SkinPaint`):

- **Camo:** close tones on each piece over a mottled material (Pebble, Rock, Grass).
- **Fade:** the tones run from the muzzle to the stock.
- **Solid:** plain colours on a material such as marble, wood, tread plate or foil.

Nine are camo challenges on every gun, 10 kills (Ash) up to 500 kills and 125
headshots (Diamond). The rest come from levels and free crates. None is sold.

## Outfits (34) and headgear (17)

- The Soldier page has Face, Outfits and Headgear tabs. Clicking anything tries
  it on; a locked item says how to earn it.
- An outfit has a rig (standard, light or heavy) and its own webbing colours.
- Headgear is caps, berets, helmets, headsets, masks and hoods. It hides hair
  (and, for masks, beards) that would stick through. Bots wear it too.
- Looks only: hitboxes and speed are the same in everything.
- The team armband and the enemy outline still tell the teams apart.

## Players who already have a profile

A player past a level gets what was added to it when their next match ends. An
old profile loads with no headgear.

## Tested

- `tests/Cosmetics.spec.luau`: every skin, hat and rig is valid, every item can
  be earned the way it says, and a player who owns everything still saves.
- In Studio: all 40 new guns spawned, fired and started a reload. Seven with
  unusual magazines were watched to the end of a reload, four were aimed, and the
  server counted damage from five.
- Headgear shows on the player, on bots and in the death replay; crates give and
  name the new items; the menus fit a simulated phone.

Not tested: saving the new items in a published server, a server full of real
players, a real phone, a controller, and whether players find the guns balanced.
