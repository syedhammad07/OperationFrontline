# Milestone 6: Presentation — design

Status: built 2026-12-19; see [M6_STATUS.md](M6_STATUS.md) for what was checked. This brings forward part of the GDD's
M6 (HUD and menus) and adds what the owner asked for on 2026-12-19: a clearer
game, a home screen you can change, sound settings and sound choices, more
maps, a livelier look and more customisation.

Owner's choices: Roblox built-ins only for the look (materials, lighting,
skies, fog, colour grading, particles, props built from parts — nothing
uploaded or bought); 3 new maps (6 in all); every sound option offered;
every customisation option offered.

## 1. Home screen

- **You join into the home screen, not the fight.** The server puts a joining
  player on a team but does not spawn them; the player attribute `InMenu` is
  true. **Play** sends the `Deploy` request (rate limited); the server clears
  `InMenu` and spawns them if the match is in a spawning phase (Waiting,
  Warm-up, Live). In Results or Vote they spawn with everyone at the next
  warm-up. The warm-up's spawn-all skips players still in the menu.
- Players in the menu count for team balance (they keep their slot), so bots
  fill the same way as before.
- After deploying, **M** (or the Menu button) opens the same screen as a pause
  menu over the live game; your character stays where it is. Death still opens
  the loadout picker as before.
- On the test range nobody is held: the home screen opens, and Play closes it.
- Layout: game title and buttons on the left (Play / Resume, Loadout,
  Customise, Settings, How to play); on the right your card (calling card,
  name, title, level, Merits, crates) and the match (map, mode, score, time).
- **Changeable:** the background is a slow camera drift over one of the loaded
  map's menu shots, which you pick (each map has 3, plus "Tour", which cycles).
  The colour theme (below) recolours the home screen and every other screen.
  Menu music plays here (Sound settings).

## 2. Settings

One `Settings` record per player, saved in the profile (schema 3), applied on
the client at once and sent to the server a moment after the last change. With
saving off (unpublished place) it still works for the session.

| Group | Setting | Values |
|---|---|---|
| Sound | Master, Weapons, Effects, Music, Interface volume | 0–100 % in 5 % steps |
| Sound | Mute all | on/off |
| Sound | Gun sound pack | Classic, Heavy, Retro, Muffled |
| Sound | Hit sound, Kill sound | 5 choices each |
| Sound | Menu music, Match music, track | on/off, on/off (default off), track list |
| Display | Colour theme | Amber, Arctic, Toxic, Crimson, Violet, Mono |
| Display | Crosshair | style (Cross, Dot, Circle, Cross + dot), colour (8), size, gap, thickness, opacity |
| Display | Enemy outlines | on/off (default on) |
| Display | HUD text size | Normal, Large |
| Home | Background | the map's shots or Tour |

Audio keeps the existing `Sound` objects (Roblox: keep working Sound code);
every sound already passes through `AudioController`, which multiplies its
volume by master × category (0 when muted). Music is new, so it uses the
Audio API (`AudioPlayer` wired to `AudioDeviceOutput`). Music ids come from
Roblox's free library and each is checked in Studio before it goes in the
list; an id that cannot be checked stays out.

Gun sound packs are a client-side transform over `SoundBank`: pitch scale,
loudness and which bundled source plays. Every pack keeps every gun's pitch
at least 0.05 from every other gun's (tested).

## 3. Customisation

Four new cosmetic kinds join skins and outfits in the catalogue, ownership,
crates and challenges:

| Kind | What it is | Seen by |
|---|---|---|
| Calling card | A banner (two colours, a pattern and a motto) | Everyone: home screen, scoreboard, "killed by" card |
| Title | A word or two under your name | Everyone: kill feed, scoreboard, "killed by" card |
| Kill effect | A burst where your victim falls (sparks, embers, confetti, frost, void) | Everyone nearby |
| Charm | A small shape hanging from your gun | You (first person; KI-049) |

Defaults: card "Recruit", title "Recruit", no kill effect, no charm. More come
from new level rewards (one at most levels below 20, so new players earn
something often), new career challenges, and crates. The server equips only
what you own and publishes the equipped card, title and effect as player
attributes, so other clients can draw them. The kill event carries the
killer's effect and the victim's position.

Also new: the crosshair editor and colour themes (Settings), and enemy
outlines for clarity.

## 4. Clearer

- Enemies get a red outline (Roblox `Highlight`, the 30 nearest only, since a
  client can show at most 31). Can be turned off.
- Bigger, higher-contrast HUD text option; the match goal shown at the start
  ("Team Deathmatch — first team to 75 kills").
- **How to play** page: controls, the goal, how unlocks work.
- A "Killed by" card on death: killer's card, title and gun.

## 5. Maps

Every map gets real materials, a sky, haze (`Atmosphere`), colour grading,
bloom and sun rays, and a few particle emitters (steam, dust, snow, embers).
`MapService` removes the previous map's lighting effects when it loads the
next map. Three new maps, each with 6 spawns a team, 3 menu shots, no terrain
(so the unit tests can build them):

| Map | Setting | Mood |
|---|---|---|
| Frostline Yard | A snowed-in rail yard: freight cars, a signal gantry, a loading shed | Overcast, falling snow |
| Lantern Row | A night market street: stalls, awnings, string lights, a footbridge | Night, warm lamps, neon |
| Dunemark | A desert outpost: walls, a water tower, a crashed cargo plane hull | Low sun, dust haze |

## Not in this milestone

Real recorded sounds and modelled art (still the GDD's retention gate),
third-person gun models (KI-049), touch controls.
