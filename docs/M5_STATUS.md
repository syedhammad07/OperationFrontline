# Milestone 5: Progression and customisation — status

**State: built and checked in Roblox Studio through the Studio MCP server;
the automated checks pass.** What still needs a person, a second client or a
published place is listed under "Not verified yet". The design is in
[M5_DESIGN.md](M5_DESIGN.md); the attachment fit table is generated into
[ATTACHMENT_FITS.md](ATTACHMENT_FITS.md).

**This milestone departs from the GDD in two places, both chosen by the
owner:** Merits (the earned currency that unlocks guns early) can also be
bought with Robux, which the GDD's no-pay-to-win rule ruled out; and it runs
ahead of the GDD's retention gate, like M4. Supply crates stay free only:
nothing random is ever sold, for Robux or for Merits.

## What was built

| Area | What | Where |
|---|---|---|
| Guns | 8 new guns (20 in all): Corsair C8, Hornet MP, Wisp PDW, Twinbore 10, Drover 44, Tribune 762, Kite B9, Bastion 50 | `src/shared/Weapons/Data/` |
| Gun unlocks | Warden M5 and P9 Service at level 1, then one gun per level from 2 to 19; any gun can be unlocked early for 300 Merits × its level | `Shared/Progression/Unlocks` |
| Weapon levels | Kills with a gun (100 XP, +50 for a headshot) raise its weapon level, to 30; each attachment unlocks at a weapon level | `Unlocks`, `Attachments` |
| Attachments | 46 attachments in 7 slots (Optic, Muzzle, Barrel, Underbarrel, Stock, Magazine, Ammo), at most 5 fitted; per-gun blocked slots, attachments that block another slot, pairs that conflict, ammo that needs a suppressor | `Shared/Weapons/Attachments`, `docs/ATTACHMENT_FITS.md` |
| Skins | 24 weapon skins: 6 camo challenges per gun, 9 level rewards, 9 crate skins | `Shared/Cosmetics/Catalog`, `Shared/Progression/Rewards` |
| Outfits | 21 outfits: a default, 5 career challenges, 9 level rewards, 6 crate outfits; worn as uniform colours with a team-colour armband | `Catalog`, `Server/Services/CareerService` |
| Merits | Match XP ÷ 10, 100 a level, duplicates from crates; spent only on early gun unlocks; three Robux packs | `Rewards`, `Career`, `Shared/Progression/MeritPacks` |
| Supply crates | Free: one every 3 finished matches and one per level from 20; published odds 60/28/10/2 % | `Rewards`, `Career.openCrate` |
| Play stats | Shots, hits (once per shot), kills and headshots per gun each match; accuracy feeds the Sharpshooter outfit | `Server/Services/ShotTally` |
| Profile | Schema 2: Merits, crates, per-gun stats, owned and equipped cosmetics, the saved loadout, purchase ids; schema-1 saves upgrade without re-paying old levels | `Shared/Progression/Profile` |
| Screens | Loadout picker: scrolling gun list with locks and prices, attachment locks and weapon level, skins, outfits, challenge progress, crates with odds; results show Merits, crates, level-ups and unlocks | `Client/UI/WeaponPicker`, `CareerPanel`, `Results` |

Server rules: every request is shape-checked (`Validate`), rate limited and
decided by `Career` against the server's profile. Guns and attachments are
checked when chosen and again when fitted at spawn; a choice that is no longer
allowed falls back to the default. On the test range (`OF_TestRange`) nothing
is locked, on the server or the client.

## Checks

`lune run scripts/check` passes: formatting, linting, strict types over all of
`src`, 335 tests in 20 files, the attachment-table check and the build. New
tests: `tests/Career.spec.luau` (32) covers the unlock table, pacing,
weapon levels, rewards, Merits, purchases granted once, crate odds and
duplicates, cosmetics and the schema-2 upgrade and round trip.

## Verified in Studio (2026-12-19)

Through the Studio MCP server, in match mode unless noted:

- Server and client start with no errors; the profile reaches the client.
- Studio test grants (`OF_DevXp`, `OF_DevMerits`, `OF_DevCrates`,
  `OF_DevWeaponKills`) apply and clear; levels pay 100 Merits each and a crate
  each from level 20.
- The picker shows the right locks, levels and prices; weapon level, owned
  camos and the next challenge; crate odds.
- From the client: a crate opens into a new item; an early unlock spends the
  right Merits; a too-expensive unlock is refused; an owned camo equips; an
  unowned camo and outfit are refused; a locked gun and a locked attachment
  are refused; a gun bought early and an unlocked attachment are accepted and
  fitted at the next spawn.
- The equipped camo colours the first-person gun.
- The default outfit: uniform body colours, the avatar's clothing removed, a
  team-colour armband.
- A full match ends with the right Merits on the results screen.
- Test range: every gun and attachment is open and the server accepts them.
- Two bugs were found and fixed: the stat line read a damage field by the
  wrong name, and the taller picker covered the respawn countdown.

## Not verified yet

- Firing: shots and hits counted for accuracy, kills credited to the right
  gun in a real fight (injected input does not reach gameplay; KI-001).
- Saving: every M5 field round-trips in the unit tests, but data stores need a
  published place.
- Robux Merit packs: the developer products exist but are off sale until a test purchase has been made (KI-050).
- Clicking the picker's buttons by hand (all the same requests were sent from
  the client and checked).
- More than one player: other players see your outfit and armband.
