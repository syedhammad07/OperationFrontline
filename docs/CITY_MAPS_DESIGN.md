# City maps: design

Owner's request (2026-12-20): replace the six maps with ten, each set in a
different real city, properly laid out and detailed. Owner's choices: the ten
replace the six; detail from parts and vetted Creator Store props (nothing
uploaded); two maps finished first, then the other eight.

## Ground rules

- **Real cities, our own layouts.** Each map takes a real city's street
  character: building types, materials, colours, signs, street clutter,
  skyline. The layouts are designed for 6v6 here; none copies another game's
  map, and each map has a fictional name (city in the subtitle).
- **No play inside places of worship.** Mosques, churches and temples may
  stand in the skyline or edge a square, but nobody fights inside one.
- **No brands, no politics.** Shop signs say what is sold (tea, sweets,
  cloth, phones) in the local language and English; no real brand names,
  slogans or flags.
- **Same footprint as before:** about 280 × 200 studs, teams spawning at the
  west and east ends with no line of sight between spawns. Three lanes:
  close (under 40 studs), medium (40–100) and one long sightline (120–200)
  for marksman rifles, broken up so it can be crossed.
- **Bots must walk it.** Bots pathfind with a 2-stud radius and 5-stud
  height: lanes at least 8 studs wide, nothing that blocks overhead below
  9 studs, stairs with 1-stud steps.
- **Budget.** At most 4,500 parts a map (was 2,000; detail needs the
  extra, and KI-059's phone check still applies). At most about 40 real
  lights. Sign text is a SurfaceGui, not parts. Thin decoration (wires,
  lattice, sign boards, fringes) never collides or stops a bullet.
- **Lights everywhere at night.** Lamps, lit windows, lanterns and neon
  signs switch on at dusk and night (the existing LampGlow switch, plus a
  window and sign switch).
- **Each map keeps its own time** (the vote can still pick another).

## The ten maps

| # | Name | City | Own time | Close lane | Medium lane | Long lane | Height |
|---|---|---|---|---|---|---|---|
| 1 | **Shahi Chowk** | Lahore, Pakistan (Walled City) | Dusk | Kinked bazaar gali under wooden jharokha balconies and tangled wires | The chowk (square): tea stalls, rickshaws, a gateway and a mosque front with two minarets on its north side | South street along the old city wall | A two-storey haveli with a courtyard and roof terrace; rooftop path over the gali |
| 2 | **Morro Azul** | Rio de Janeiro, Brazil (hillside favela) | Midday | Becos: narrow alleys between stacked brick houses | Terraces linked by stairways, water tanks on every roof | The avenue at the foot of the hill, buses and shops | Three terrace levels; the quadra (football court) at the top |
| 3 | **Khan al-Hareer** | Aleppo, Syria (old city souq) | Morning | Vaulted souq lanes, shuttered stalls | A caravanserai courtyard with arcades | The street up to the citadel's ramp | Khan gallery and roofs over the souq |
| 4 | **Girni Lane** | Mumbai, India (chawls and a local line) | Midday (monsoon haze) | Chawl galleries around a courtyard | Market street with handcarts | The railway: platform, footbridge, a stopped local train | Chawl galleries (3 floors) and the footbridge |
| 5 | **Old Clock Square** | Prague, Czechia (Old Town) | Dusk | Cobbled lanes and passages | Arcades around the square | The square itself and a tram street | Clock tower gallery, attic windows |
| 6 | **Iron Loop** | Chicago, USA (under the elevated railway) | Midday, overcast | Alley with fire escapes and dumpsters | Street under the steel tracks | The elevated track and station | Station platform on the tracks, a parking garage |
| 7 | **Paseo Azul** | Havana, Cuba (seafront and Centro) | Morning | Courtyards of crumbling colonial houses | Arcaded street of columns, old cars | The seawall promenade | Balconies and flat roofs |
| 8 | **Kitsune Alley** | Tokyo, Japan (bar alleys and a rail viaduct) | Night | Yokocho alleys under lanterns | The street under the rail viaduct | A wide crossing with neon signs | Stairs to second-floor bars, the viaduct walkway |
| 9 | **Bab al-Nahas** | Cairo, Egypt (Islamic Cairo) | Midday | Mashrabiya-lined lanes | Market street through a stone gate | The main street past the minarets | A courtyard house's upper gallery, the gate's top |
| 10 | **Rue des Escaliers** | Montreal, Canada (Plateau in winter) | Dusk, snowing | The ruelle (back lane) with sheds and fences | Rows of triplexes with outdoor iron stairs | The wide street with a church at its end | Straight iron stairs to second-floor balconies |

Map 3 is set in a city badly damaged in a recent war. It is shown as a
working market in peacetime (no ruins, no sides); swap it for another city
if you'd rather not use Aleppo at all.

## Detail kit (CityKit)

New building blocks used by every city map, beside MapKit:

- **Facade block:** a solid building mass with a detailed street front
  (windows with sills, shutters or bars, floor bands, a shop front with a
  roll-up shutter or door, a sign, balconies) and a roofline (parapet, water
  tanks, AC units, aerials). Most of the city is these; a few buildings per
  map can be entered.
- **Jharokha / mashrabiya balcony, awning, market stall, sign** (text in the
  city's language and English), **overhead wires**, **dome, minaret, arch**,
  **road with kerbs and markings**, **auto-rickshaw**, **tree and palm**,
  **water tank**, **backdrop skyline** (cheap blocks beyond the boundary so
  the horizon is a city, not an empty plain).
- All variation is seeded, so a map builds the same way in every server.

## Removing the six old maps

Done 2026-12-21, once all ten were built and checked in Studio. The six M6
maps (Vessen Quay, Saltworks, Heliostat, Frostline Yard, Lantern Row,
Dunemark) are gone from MapService, the map tests and the README; Heliostat's
moving mirrors went with them, and so did MapService's runner hook for maps
with moving parts. The M4, M6 and M7 status docs still name the old maps as
the record of what was built then. The store thumbnails still show old maps
(KI-064).
