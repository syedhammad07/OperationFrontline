# Milestone 6: Presentation — status

**State: built and checked in Roblox Studio through the Studio MCP server;
the automated checks pass (21 spec files).** What still needs a person at
the keyboard or a published place is listed under "Not verified yet". The
design is in [M6_DESIGN.md](M6_DESIGN.md).

Owner's choices (2026-12-19): Roblox built-ins only for the look; 3 new maps;
every sound option; every customisation option.

## What was built

| Area | What | Where |
|---|---|---|
| Home screen | Every player joins on it (no spawn until Play). Play / Resume, Loadout, Customise, Settings, How to play; the player's card, level, Merits and crates; the match in progress. The camera drifts over the map's three menu shots (a tour, or one chosen in Settings). M opens it mid-match as a pause menu. Roblox chat is hidden while it is open. | `Client/UI/HomeScreen`, `Server/Services/SpawnService` (InMenu, Deploy) |
| Settings | Sound: master, weapons, effects, interface and music volumes, mute all, menu and match music on/off, track, gun sound pack, hit sound, kill sound. Display: colour theme, large HUD text, enemy outlines, home background. Crosshair: style, colour, size, gap, thickness, opacity. Saved with the profile (schema 3). | `Shared/Settings/Settings`, `Client/Settings/SettingsClient`, `Client/UI/SettingsPanel` |
| Sound | 4 gun packs (Classic, Heavy, Retro, Muffled), 5 hit and 5 kill sounds, every sound on a volume category; 6 music tracks from Roblox's licensed library through the Audio API | `Shared/Audio/SoundBank`, `Shared/Audio/Music`, `Client/Audio/AudioController`, `Client/Audio/MusicPlayer` |
| Themes | 6 accent colours (Amber, Arctic, Toxic, Crimson, Violet, Mono) repaint every screen at once | `Client/UI/UiKit` |
| Customisation | 16 calling cards (6 patterns), 19 titles, 8 kill effects, 9 gun charms; earned from levels 2–60, career challenges and supply crates; Customise page to equip them | `Shared/Cosmetics/Catalog`, `Shared/Progression/Rewards`, `Client/UI/CustomisePanel`, `CardView` |
| Shown to others | Cards and titles in the kill feed and on the "Killed by" card; kill effects burst where the victim fell for everyone nearby; charms hang on your first-person gun | `Client/Effects/KillEffects`, `Client/UI/KilledBy`, `Client/Weapons/ViewModel` |
| Clearer | Red outline on the 30 nearest enemies (only where visible, never through walls); health number turning red when low; magazine count turning red at 5; match goal announced at the start; "Killed by" card; How to play page; crosshair editor | `Client/Effects/Outlines`, `Client/UI/Hud`, `MatchHud` |
| Look | Every map part takes a real material from its colour; per-map colour grade, bloom, sun rays, clouds, indoor light; Future lighting; ground to the horizon; weather (snow, dust, embers); working street lamps | `Server/Maps/MapKit`, `MapService`, `default.project.json` |
| Maps | 3 new maps (6 in all): **Frostline Yard** (snowy rail yard, overcast), **Lantern Row** (night market, lamps and neon), **Dunemark** (walled desert outpost at dusk). The 3 old maps restyled. Each has 6 spawns a team and 3 menu shots. | `Server/Maps/FrostlineYard`, `LanternRow`, `Dunemark` |

## Checked in Studio (2026-12-19)

- Join: the home screen opens, the camera drifts over Vessen Quay, menu
  music plays (Exfiltrate), no character until Play.
- Play: the server spawns the player, the camera returns to first person,
  the HUD shows (health number, crosshair), menu music stops.
- M (through the test hook): the pause menu opens over the live match with
  RESUME; the match panel reads "In progress".
- Settings page: all three tabs render; changing the theme to Arctic turned
  every accent blue at once; volume steps apply to the music at once.
- Customise page: cards list with rarity colours, locks and how to earn
  each (level, challenge, crates); Recruit shows as equipped.
- A kill sent from the server with an effect: the gold burst played and the
  "Killed by" card showed the killer, the gun and HEADSHOT.
- Equipping through the server: after a test level-up, the Private title and
  Dawn card equipped (the player's Title and Card attributes changed); a
  title not owned was refused.
- Kill feed with a killer whose display name differs from the username: the
  feed shows the killer's title, and the "Killed by" card appears for the
  victim (players are now matched by user id, KI-061).
- Enemy outlines: two enemy bots placed in view were drawn with a red
  outline.
- All six maps load through MapService; Lantern Row, Frostline Yard and
  Dunemark were looked at from their menu shots after the look fixes below.
- Fixed after looking: the card and match panel overlapped; the chat window
  covered the title (the menu now hides Roblox chat while open; checked in
  the rebuilt place); the sparkle texture made rain and snow look like stars
  (snow now uses soft flakes, Vessen Quay has no rain); corroded-metal
  wagons looked like camouflage; every map ended in a cliff over empty sky;
  Lantern Row's bloom was too strong; Dunemark's dunes stuck out as wedges.

Automated (Lune): settings cleaning and steps, sound packs and choices,
profile schema 3 upgrade and round trip, the new cosmetics and their
sources, all six maps build with clear spawns, three menu shots outside any
solid part, and modest part counts (231–718).

## Not verified yet

- Real clicks on the menu, the M key, and every crosshair style and colour
  (KI-058): Studio's injected input does not reach the game.
- Settings and new cosmetics surviving a rejoin (KI-056): needs the
  published place.
- Kill effects and titles from a second real player; charms are first
  person only (KI-054).
- Frame rate with lamps and particles on phones (KI-059).
