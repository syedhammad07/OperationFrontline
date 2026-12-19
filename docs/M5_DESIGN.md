# M5 design: progression, unlocks, attachments and cosmetics

Status: built; see [M5_STATUS.md](M5_STATUS.md) for what was checked. This expands the GDD's Progression,
Attachments and Monetisation sections. Where it disagrees with the GDD, this
file wins and the difference is listed under "Changes from the GDD".

Phantom Forces was studied for the *kinds* of feature players expect from a
Roblox shooter (rank unlocks, per-gun kill unlocks, an ammo slot, skins).
Nothing here copies its names, numbers, art or menus; where its approach
was random paid cases, we chose a different one.

## What the player sees

* **Player level 1–100** from match XP (unchanged rules in `Xp.luau`).
  Levels 2–19 each unlock **one new gun**. From level 20, every level gives
  Merits and a free supply crate, and every fifth level a named cosmetic.
* **Weapon level 1–30** per gun, from kills with that gun. Attachments unlock
  by weapon level, so a gun you use a lot opens up.
* **Camo challenges** per gun (kills and headshots) give that gun its skins,
  ending in a mastery skin.
* **Career challenges** (total kills, headshots, wins, accurate matches) give
  character outfits.
* **Merits** are earned by playing and spent to unlock a gun before its
  level. They can also be bought with Robux (see Merits).
* **Supply crates** are free: one for every three finished matches, and one
  for each level from 20 up. They hold cosmetics only. They cannot be bought,
  with Robux or with Merits.
* **Stats**: kills, deaths, headshots, accuracy, wins, and the same per gun.

## Gun unlocks (player level)

| Level | Gun | Class | New |
|---|---|---|---|
| 1 | Warden M5 | Assault rifle | |
| 1 | P9 Service | Pistol | |
| 2 | Vexa 9 | SMG | |
| 3 | Breaker 12 | Pump shotgun | |
| 4 | Kestrel 45 | SMG | |
| 5 | Mag 44 | Revolver | |
| 6 | Ridgeback BR | Burst rifle | |
| 7 | Corsair C8 | Carbine (assault rifle) | ✓ |
| 8 | Marshal 14 | Marksman rifle | |
| 9 | Hornet MP | Machine pistol | ✓ |
| 10 | KR-7 | Assault rifle | |
| 11 | Wisp PDW | SMG | ✓ |
| 12 | Halberd .338 | Bolt sniper | |
| 13 | Twinbore 10 | Double-barrel shotgun | ✓ |
| 14 | Hammer LMG | LMG | |
| 15 | Drover 44 | Lever-action (marksman) | ✓ |
| 16 | Raptor 12 | Auto shotgun | |
| 17 | Tribune 762 | Battle rifle (assault rifle) | ✓ |
| 18 | Kite B9 | Bullpup rifle (assault rifle) | ✓ |
| 19 | Bastion 50 | Semi-auto anti-materiel (sniper) | ✓ |

The table lives in `Shared/Progression/Unlocks.luau`; a test checks that every
registered gun appears exactly once.

### The eight new guns

All use existing classes and fire modes, so firing, the server checks and
the bots need no new rules. Numbers are grey-box, to be tuned in play tests.

| Gun | Role | Dmg max/min | RPM | Mag | Notes |
|---|---|---|---|---|---|
| Corsair C8 | Short carbine: fast handling, short range | 28/20 | 800 | 30 | |
| Hornet MP | Automatic secondary, very fast, little range | 20/11 | 1100 | 20 | Pistol class, Auto + Semi; no barrel slot |
| Wisp PDW | SMG with rifle-like range, slow fire | 26/18 | 850 | 40 | |
| Twinbore 10 | Two shells, devastating close | 20/6 per pellet, 10 pellets | 240 | 2 | Semi; reloads both shells at once; no magazine slot |
| Drover 44 | Lever-action: headshot kills, cycles each shot | 62/50 | 100 | 8 | Bolt mode, loads a round at a time; no magazine slot |
| Tribune 762 | Heavy automatic, hits hard, kicks hard | 45/34 | 520 | 20 | Auto + Semi |
| Kite B9 | Bullpup: rifle in a compact body, very steady | 30/22 | 750 | 30 | No stock slot |
| Bastion 50 | Semi-auto anti-materiel: two fast body shots | 85/70, head ×2.0 | 90 | 7 | Slowest gun to aim and move with |

## Merits and unlocking early

* **Earned:** match XP ÷ 10 (≈200 a match), 100 per level gained, and
  duplicates from crates (50 / 150 / 400 / 1,000 by rarity).
* **Spent on:** unlocking a gun before its level, for 300 × its unlock level
  (Corsair C8 at level 7 costs 2,100; Bastion 50 costs 5,700). Nothing else
  for now. Attachments stay earned by weapon level, never bought.
* **Bought:** three Merit packs as developer products. The product ids are
  empty until the products are created on Roblox, and the shop button stays
  hidden until then.

Purchases are granted once: the purchase id is stored in the profile with the
Merits, in the same save, and Roblox is told the purchase went through only
after that save succeeds. This cannot be tested in an unpublished place.

## Weapon levels and attachments

Weapon XP: 100 per kill with that gun, +50 if the kill was a headshot. Level
*n* → *n*+1 needs 400 + 100 × (*n* − 1), so level 2 comes after 4 kills,
level 10 after about 72 and level 30 after about 520.

### Slots and limits

Seven slots: **Optic, Muzzle, Barrel, Underbarrel, Stock, Magazine, Ammo.**
At most **five** fitted at once, so a full build means leaving two slots
empty. Every stat change adds up as a percentage and each stat is capped
(`Attachments.CAPS`).

### Fit rules (what can and cannot go on a gun)

Every rule is data in `Attachments.luau`. The full can/can't table is
generated from the code into `docs/ATTACHMENT_FITS.md` by
`lune run scripts/attachment-table`, so it can't drift.

1. **Class list:** e.g. scopes only on rifles and up, chokes only on shotguns.
2. **Gun-only items:** e.g. the 1.5x bullpup optic only on the Kite B9, the
   pistol stock only on the P9 Service and Hornet MP.
3. **Excluded guns:** an item a class could take but one gun can't.
4. **Blocked slots on the gun:** revolvers, the Twinbore and the Drover have no
   magazine slot; the Kite B9 has no stock slot; the Hornet MP has no barrel.
5. **Items that block a slot:** the integrally suppressed barrel takes the
   muzzle slot too.
6. **Conflicts:** two items that can't be fitted together, e.g. a drum magazine
   with a light stock.
7. **Requirements:** subsonic ammo needs a suppressor (either kind or the
   integral barrel).

### Ammo

| Ammo | Fits | Effect |
|---|---|---|
| Hollow point | Not shotguns | +8% damage, −15% range |
| Penetrator | Not shotguns | +20% bullet speed, −5% damage |
| Overpressure | Not shotguns | +15% bullet speed, +10% range, +10% recoil |
| Subsonic | Not shotguns; needs a suppressor | −20% bullet speed, −8% recoil |
| Slug | Shotguns | One projectile at 5.5× pellet damage, +30% range |
| Birdshot | Shotguns | 12 pellets at 0.55× damage, wider spread |
| Flechette | Shotguns | Tighter spread, 0.85× pellet damage, +15% range |

## Cosmetics

* **Weapon skins** recolour the gun's body, furniture and metal parts. A
  skin from a camo challenge is owned for that one gun; a skin from a level
  reward or crate works on any gun.
* **Character outfits** recolour shirt and trousers. A team-coloured armband
  is always added, so teams stay readable whatever the outfit.
* Rarity: Common, Rare, Epic, Legendary.

### Camo challenges (every gun)

| Challenge | Skin |
|---|---|
| 10 kills | Ash |
| 50 kills | Olive Drab |
| 25 headshots | Tidewater |
| 150 kills | Copperline |
| 75 headshots | Night Ops |
| 300 kills and all of the above | Gold Standard (mastery) |

### Career challenges (outfits)

| Challenge | Outfit |
|---|---|
| Start | Recruit |
| 100 kills | Field |
| 50 headshots | Marksman |
| 10 wins | Veteran |
| 10 matches at 35%+ accuracy (50+ shots) | Sharpshooter |
| 1,000 kills | Elite |

### Level rewards from 20

Every fifth level gives a named cosmetic (alternating weapon skin and
outfit, ending with the Commander outfit and Laurel skin at 100). Every level
from 20 gives 100 Merits and a crate.

### Supply crate odds

| Rarity | Chance | Duplicate → Merits |
|---|---|---|
| Common | 60% | 50 |
| Rare | 28% | 150 |
| Epic | 10% | 400 |
| Legendary | 2% | 1,000 |

The odds are shown before a crate is opened, even though crates are free.

## Saving

The profile moves to schema 2. A schema-1 profile is upgraded on load; every
new field has a validator, so bad data is refused rather than dropped and
overwritten. New fields: Merits, shots fired and hit, per-gun stats, guns
unlocked early, owned and equipped cosmetics, the saved loadout and
attachments, crate counts, accurate matches, the highest level rewarded, and
the last 50 purchase ids.

Progress comes from finished matches, as XP already does. A player who leaves
mid-match keeps nothing from that match.

## Server checks

Unlocks are only real if the server enforces them:

* choosing a gun checks it is unlocked;
* choosing attachments checks each one's weapon level;
* spawning checks both again, because the profile can finish loading after the
  first spawn (anything not allowed falls back to the starter loadout);
* equipping a cosmetic checks ownership;
* spending Merits and opening crates run only on the server, rate limited.

## Testing in Studio

Injected input doesn't reach the game, so in Studio only, setting these
Workspace attributes grants progress to every player in the playtest:
`OF_DevXp` (number), `OF_DevMerits` (number), `OF_DevWeaponKills`
(`"KR7:150"`). They are ignored outside Studio.

## Changes from the GDD

1. **Pay-to-win (decided by the project owner):** Merits can be bought with
   Robux and buy guns early. The GDD said nothing that changes play could be
   bought. Guns only, never attachments; every gun is still earnable by
   playing.
2. **Starter guns:** one rifle and one pistol at level 1, then one gun per
   level to 19, instead of two starters per class and every launch gun by 30.
3. **Roster:** 20 guns instead of 12.
4. **Seventh attachment slot (Ammo)**; the five-attachment limit stays.
5. **Crates are in at M5** but are free only; the GDD's no-paid-loot-boxes rule
   holds, and Merits can never buy crates.

## Pacing check

With a typical match (about 2,000 XP), each of levels 2–19 takes 0.5–1.2
matches (6–15 minutes). That is faster than the GDD's 20–30 minutes per
unlock, on purpose: the user asked for a gun every level. A test pins the
range so a later XP change can't silently stretch it.
