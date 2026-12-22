# Audit scoring rubric

Written on 2026-12-22, **before** any of the fixes that followed the 5/10 audit, so
the next audit is scored against fixed rules and not against the wish for a
higher number. Scores are whole or half points.

| Score | Meaning |
| --- | --- |
| 9-10 | Matches the best Roblox shooters. Needs evidence from real players. |
| 8 | Polished. Tested in play, no known bug a player would notice, nothing placeholder. |
| 7 | Good. Tested in play, small known faults only. |
| 6 | Works and is acceptable, but has a visible weakness. |
| 5 | Works, with faults players will notice. |
| 4 or less | Broken, missing or placeholder. |

**Rules**

1. A score above 7 needs a live test of that area. Reading the code is not enough.
2. A category is capped at 7 when its main risk is untested, and at 6 when it is a
   matter of taste or hearing that only a person can judge.
3. Overall is not an average: it cannot be more than 1.5 above the weakest of
   gameplay, combat, bots, new-player experience and presentation.

| Area | 6 needs | 8 needs | Cap while untested |
| --- | --- | --- | --- |
| Gameplay | full match with no blocker | two modes, average life over 25 s, deaths readable | - |
| Movement | slide, sprint, crouch work | crouch lowers the hitbox, frame-steady, no sticking | - |
| Shooting | every class confirmed | all 20 guns confirmed, no sights covering the target | - |
| Weapon balance | no gun strictly beats another | time to kill 0.2-0.6 s in every gun's own range | 7 without player data |
| Combat feedback | hit marker, damage direction | plus sounds, readable deaths, refused shots under 1% | - |
| Bot intelligence | shoot, chase, reload | strafe, retreat, hunt last-seen place | - |
| Bot difficulty | new players survive 20 s | scales with skill, measured at both ends | 7 without player data |
| Map design | three routes, no dead ends | no blank streets, distinct landmarks | - |
| Map balance | spawns safe | win split near even over many matches | 7 without player data |
| Spawns | no spawn in view | measured over a full match in both modes | - |
| Graphics | readable at every time of day | no plain walls or block guns | - |
| Animations | guns move with the player | reload, hands and third person animated | - |
| Sound | real recordings | mixed and approved by a person | 6 until heard by a person |
| UI/UX | no overlaps, text 14 px or more | plus phone layouts | - |
| Menu | every page works | in-match menu checked by hand | 7 until a person clicks it |
| Modes | two modes | three modes | - |
| Progression | levels, unlocks, challenges | daily goals, saving tested on the live game | 7 until saving is live-tested |
| Performance | 60 fps p95 on this PC | 60 fps on a weak phone | 7 without a phone |
| Optimisation | no long hitch in play | load pause under 1 s | - |
| Networking | plays at 100 ms | tested with two real players | 6 without two players |
| Security | shots checked | movement checked too | - |
| New player | controls explained | first match guided, first bots easy | 7 without real new players |
| Replayability | unlocks | daily goals and two modes | 7 without retention data |
| Presentation | consistent look | nothing placeholder | - |
