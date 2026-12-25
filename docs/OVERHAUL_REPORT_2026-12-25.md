# Operation Frontline: visual, weapon, animation and menu overhaul

25 December 2026. Nothing here has been published; the live game is unchanged.

How to read it: "seen" means watched in a running Studio playtest; "measured" means a number from a script in a running playtest; "checked by test" means one of the automated tests covers it. Grades are my own opinion, out of 10, against what a good Roblox shooter looks like, not against Call of Duty.

## 1. Executive summary

**What was wrong, and why**

| Complaint | Cause found |
|---|---|
| Soldiers glide | Bots played no animation at all: Roblox's walking script only runs for players. The gun in your own hands had no walking motion either. |
| Guns look plain | Every gun was built from plain blocks and cylinders, and many shared the same grip, magazine and stock. |
| Maps look flat | Lighting lifted every shadow to nearly the same brightness, colours were too strong, and windows, doors and shutters were flat blocks. |
| Hard to pick a gun | The loadout was a text list. There was no picture of the gun, and the numbers had no scale. |
| Attachments are guesswork | You clicked a line of text to step through options, and never saw the part on the gun. |

**What changed**

- New walking, running, crouching, jumping, landing and sliding for every soldier, bots included.
- All 20 guns rebuilt from new shaped pieces, each with its own proportions and sights.
- New lighting, materials and shaped windows, doors, shutters, railings and shop goods across the 12 maps.
- A loadout screen with a 3D gun you can turn, real numbers and categories.
- An attachment bench: try parts on, compare, then fit or undo.
- Home, settings, customise, scoreboard, results, vote, map change and in-match screens restyled to match.

**Result:** the game is as smooth as before on this PC while drawing about twice the detail. All 666 automated tests pass. It has not been measured on a real phone.

## 2. Graphics and textures

| Before | After |
|---|---|
| ![](overhaul_2026-12-25/before/iron-loop.jpg) | ![](overhaul_2026-12-25/after/iron-loop.jpg) |
| ![](overhaul_2026-12-25/before/canal-dorato.jpg) | ![](overhaul_2026-12-25/after/canal-dorato.jpg) |
| ![](overhaul_2026-12-25/before/khan-al-hareer.jpg) | ![](overhaul_2026-12-25/after/khan-al-hareer.jpg) |
| ![](overhaul_2026-12-25/before/kitsune-alley-night.jpg) | ![](overhaul_2026-12-25/after/kitsune-alley-night.jpg) |
| ![](overhaul_2026-12-25/before/rue-des-escaliers.jpg) | ![](overhaul_2026-12-25/after/rue-des-escaliers.jpg) |

- **Lighting:** less flat fill light, so shadows and shapes read. Each time of day has a minimum brightness, so enemies stay visible at dusk and night. Colour strength is capped on every map.
- **Materials:** one shared rule gives each surface brick, plaster, wood, metal or stone from what the part is, so the maps match each other.
- **Shapes:** window frames with glazing bars, panelled doors, slatted shutters, cornices, railings, air conditioners, lanterns, foliage and shop goods. All made in Studio for this game: no outside models, nothing uploaded.
- **Snow map fixed:** Rue des Escaliers burned out to white in the evening. Snow throws light back, so that map now has its own lower exposure and softer glow. (Its "before" picture is from midway through this work, with the new windows already in.)
- **Seen:** all 12 maps were looked at after the change, each from one or two spots and at one time of day (Rue des Escaliers at all four). Not every street was walked. More: [Bab al-Nahas](overhaul_2026-12-25/after/bab-al-nahas.jpg), [Old Clock Square](overhaul_2026-12-25/after/old-clock-square.jpg), [Paseo Azul](overhaul_2026-12-25/after/paseo-azul.jpg), [Shahi Chowk at night](overhaul_2026-12-25/after/shahi-chowk.jpg).
- **Still plain:** see section 8.

**Grade: 7/10** (was about 5). Streets now have depth and texture. Cars, stalls and distant skylines still look simple.

## 3. Weapon detailing

| Before | After |
|---|---|
| ![](overhaul_2026-12-25/before/guns.jpg) | ![](overhaul_2026-12-25/after/guns.jpg) |

The two pictures show the same 20 guns in a different order. "Pieces" counts the parts of the gun without arms. On every gun, the grip, magazine, muzzle, sights, trigger and stock were redrawn as shaped pieces, and metal, plastic, rubber and wood are now separate materials.

| Gun | What makes it itself | What was improved | What is still weak | Pieces |
|---|---|---|---|---|
| Warden M5 | Clean carbine: slim handguard, round red dot | Open collapsing stock, full-length rail, smooth magazine | Body is the simplest rifle shape | 48 |
| Vexa 9 | Tube body, long straight magazine, open sights | Drilled barrel jacket, wire stock with a rubber pad | Small open sights are thin | 39 |
| Hammer LMG | Belt box, carry handle, ribbed barrel, bipod | Lidded box with a belt climbing out, folded bipod | The belt does not move as it fires | 70 |
| Halberd .338 | Tan bolt-action chassis, long scope | One-piece stock with a thumbhole, side-cut brake | No wear on the large tan panels | 57 |
| Breaker 12 | Pump, red spare shells on the side | Rounded shells, drilled heat shield, shaped pump | No shell is seen in the hand while loading | 48 |
| P9 Service | Square service pistol | Bevelled slide, rail under the barrel, textured grip, a real magazine | The magazine change is mostly below the screen | 20 |
| KR-7 | Stamped steel, warm wood, tall front sight | Magazine in one smooth curve, slanted muzzle, riveted body | Wood grain is Roblox's standard one | 46 |
| Ridgeback BR | Sand body, rails all round, small glass sight | Open-frame stock, grooved rails, angled cuts in the body | Shares its open stock style with the Raptor | 51 |
| Kestrel 45 | Flat square body, fat hood on the muzzle | Drilled hood, cut-out stock, reflex sight | Large flat sides | 39 |
| Marshal 14 | Dark wood, scope | Thumbhole stock in one piece (it was two bars) | Scope body is plain | 54 |
| Raptor 12 | Thick box-fed shotgun | Huge slotted brake, open stock, ribbed box magazine | Shares its open stock style with the Ridgeback | 51 |
| Mag-44 | Silver revolver, dark wood grips | Grooved cylinder, heavier barrel, shaped grip | No bullets are seen in the hand; cylinder stays shut | 19 |
| Corsair C8 | Short black and tan carbine, square sight | Cone muzzle, padded wire stock, tan grip panels | Shares its receiver style with the Warden | 61 |
| Hornet MP | Machine pistol, over-long magazine | Ports cut in a silver slide, stepped magazine | The magazine change is mostly below the screen | 23 |
| Wisp PDW | One smooth shell, magazine along the top | Rounded shell with vents, clearer top magazine | Bullets in the magazine never run down | 34 |
| Twinbore 10 | Side-by-side barrels, two hammers | Two true barrels, shaped silver action | Barrels do not tip open; no shells in the hand | 32 |
| Drover 44 | Brass frame, loop lever, slim old scope | Real loop lever, tube under the barrel, shaped wood | No bullet is seen in the hand while loading | 46 |
| Tribune 762 | Long olive battle rifle | Tube body, finer ribs on the handguard, straight stock | Body is plain next to the handguard | 47 |
| Kite B9 | Bullpup: magazine behind the grip | One joined tan shell, padded back end | Few small details on the shell | 39 |
| Bastion 50 | Largest gun: giant scope, bipod | Drilled shroud, huge brake, cut-out stock | No wear on its large flat sides | 63 |

**In your hands**

| | |
|---|---|
| ![](overhaul_2026-12-25/before/first-person.jpg) Before | ![](overhaul_2026-12-25/after/first-person.jpg) After (the same Warden M5, now with a scope. My test display drew it, so the counter in the corner still says Vexa 9) |
| ![](overhaul_2026-12-25/after/reload-vexa.jpg) Reloading | ![](overhaul_2026-12-25/after/sniper-scope.jpg) Halberd .338 scope |

- **All 20 guns tested in a running match:** each was chosen, fired and reloaded. The server accepted every shot, and every reload finished within 0.04 seconds of its set time.
- Aiming was seen on all 20 guns, and the sights line up with the aiming point.
- Muzzle flash, ejected cases and bullet marks were seen. The flash is now meant to be faint through a scope; that is changed in the code, but I did not catch the exact moment in a picture.
- **Two reload bugs found and fixed:** on many guns the magazine floated away from the hand halfway through a reload, and the P9 had no magazine at all.

![](overhaul_2026-12-25/after/reload-all.jpg)

All 20 guns frozen partway through a reload, before the P9 got its magazine ([the P9 now](overhaul_2026-12-25/after/reload-p9.jpg)).

**What remains:** the guns are made of shaped parts, not sculpted models with painted textures, so there is no fine engraving, wear or scratches. That needs a 3D artist and uploaded models.

**Grade: 7.5/10** (was about 5).

## 4. Character animation

![](overhaul_2026-12-25/after/bot-running.jpg)
![](overhaul_2026-12-25/after/jump.jpg)
![](overhaul_2026-12-25/after/crouch.jpg)

Each picture shows one soldier frozen at several moments. Before, for comparison: [a bot running](overhaul_2026-12-25/before/bot-running.jpg).

**System:** each player's computer works out every soldier's steps from how that soldier really moves. A foot is planted on the ground and stays there until it lifts. It covers walking, running, sprinting, going backwards and sideways, turning, crouching, sliding, jumping and landing. Nothing extra is sent over the network.

**Foot sliding, measured** (a share of body speed: 0 is planted, 1 is gliding)

| | Before | After, typical | After, worst tenth |
|---|---|---|---|
| Bots | about 1.0 | 0.12 | 0.38 or more |
| Your own soldier | not measured | under 0.01 | up to 0.2 in the worst hundredth |

**Do walking and running look natural now?** Yes for your own soldier, and mostly for others. Legs, arms and body move at the right speed, running is clearly different from walking, and stops, turns, jumps and landings blend. The gliding is gone, but the feet of bots and other players can still slip a little.

**Two players:** tested with a local server and two game windows. Each saw the other run at the full 16 studs a second with full strides, and a planted foot typically drifted about 4% of the distance travelled. Treat that as a rough figure: it comes from only 38 footsteps, both windows ran at about 15 frames a second in the background, and it was read between drawn frames, not from them. Some steps drifted much more. It has not been tried over a real internet connection.

**Grade: 7.5/10** (was about 3).

## 5. Weapon selection screen

| Before | After |
|---|---|
| ![](overhaul_2026-12-25/before/loadout.jpg) | ![](overhaul_2026-12-25/after/loadout-guns.jpg) |

- Large 3D gun you can turn and zoom, a picture on every card, and category filters.
- Real numbers from the same data the game uses to shoot. There are no invented stats, and a test checks this.
- Each card says whether a gun is equipped, unlocked or locked, and what it takes to unlock.
- Tested with real clicks: choose, equip, filter, unlock with Merits, close. The 3D gun is removed when the screen closes.
- Fits a phone-sized screen: [phone picture](overhaul_2026-12-25/after/phone-guns.jpg).
- **Bug found and fixed in the final playtest:** being killed with the loadout open drew the home menu on top of it. Now the loadout stays, and Back leads to the home menu. (Tested by setting my health to zero, not with a kill by a bot.)

**Grade: 8/10** (was about 3).

## 6. Attachment screen

![](overhaul_2026-12-25/after/loadout-attachments.jpg)

- Parts appear on the 3D gun as you try them, before anything is fitted.
- Better numbers turn green and worse ones red, compared with what is fitted now.
- "Fit these", "Show fitted" and "Undo".
- Only parts that suit the gun are offered. Parts that clash are refused, and the card says why.
- The server uses the same rules, so what you fit is what you get in a match.

**Grade: 8/10** (was about 3).

## 7. Performance

Same test both times: a freshly started playtest, Jade Harbour by day, 75 seconds of automated fighting, this PC, Studio. It was measured before the last small fixes (menus, the reload hand, the P9's magazine and the snow map's brightness), which add almost nothing to draw.

| | Before | After |
|---|---|---|
| Typical frame | 16.6 ms | 16.6 ms |
| Slowest 1% of frames | 19.9 ms | 20.1 ms |
| Worst frame | 29.4 ms | 28.2 ms |
| Processor time per frame | 8.8 ms | 9.3 ms |
| Graphics time per frame | 2.2 ms | 2.5 ms |
| Triangles drawn (typical) | 19,142 | 44,760 |
| Draw calls (typical) | 82 | 108 |
| Memory at the end, Studio included | 3,423 MB | 3,246 MB |

- **Regression:** about half a millisecond more processor time and a third of a millisecond more graphics time per frame. It costs nothing you can feel on this PC, but a weak phone has less room. To keep it low, the steps of very distant soldiers are worked out only every third frame, the small gun pictures are drawn once, and only the large gun turns.
- **Memory:** too mixed up with Studio's own use to call an improvement.
- **3D gun previews:** opening the loadout adds about 9 MB. Its slowest 1% of frames is 24.3 ms, against 22.2 ms with it closed. No preview parts are left after closing.
- An earlier "before" reading showed much worse stutter. My own measuring script caused it, so I threw it out. I am not claiming a stutter improvement.

**Grade: 7/10.** Good on a PC; unproven on phones.

## 8. Outstanding issues

1. **Not measured on a real phone.** Menus were checked at iPhone 13 size in Studio only.
2. Cars, shop signs and market stalls are still simple shapes; Jade Harbour's taxi is the plainest.
3. Distant skylines (Jade Harbour, Rue des Escaliers) are plain blocks, and Canal Dorato's water is flat.
4. Guns have no painted wear or engraving (section 3).
5. Bots' and other players' feet still slip now and then (section 4).
6. On guns loaded one round at a time, the revolver and the double-barrel, no bullet is seen in the hand. The Drover 44's lever and some attachments were not checked in first person.
7. Sound was not judged: I cannot hear the game.
8. Saving progress cannot be tested in Studio, so it needs a check in the published game.

## 9. Final assessment

| Area | Score | Why |
|---|---|---|
| Graphics | 7 | Real depth and shadow now; far scenery is plain |
| Textures and materials | 7 | One consistent rule; Roblox's built-in materials only |
| Environmental detail | 7 | Windows, doors and shops have shape; cars and stalls lag |
| Weapon modelling | 7.5 | 20 clearly different guns; no painted fine detail |
| Weapon animations | 7 | Aiming, firing and reloading work on all 20; made in code, not by an animator, and some hands load nothing you can see |
| Character movement animations | 7.5 | Walk, run, crouch, jump and land all work |
| Walking and running | 7.5 | Feet mostly stay planted; others' feet slip at times |
| Weapon selection UI | 8 | Clear, fast, real numbers |
| Weapon 3D preview | 8 | Large and turnable, cleans up after itself |
| Attachment interface | 8 | Try, compare, fit, undo |
| Attachment 3D preview | 7.5 | Updates at once; small parts are simple |
| Overall UI/UX | 7.5 | One style everywhere; needs real players to test it |
| Performance | 7 | No loss you can feel on PC; phones unmeasured |
| Visual consistency | 7.5 | Guns, maps and menus belong together; the cars stand out |
| **Overall implementation** | **7.5** | A large step up, with the gaps in section 8 |

Restore point if you dislike any of it: git commit `ae596a1`, the last commit before this work.
