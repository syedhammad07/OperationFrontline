# Overhaul status (working notes)

Restore point: git `ae596a1`; scratch backup 41.

## Baseline (build OF_UV, same code as the live game)
- Bots: 0 animation tracks while moving (their `Animate` is a client script that never runs on NPCs).
- Performance: the first reading (p99 37.2 / max 69.1 ms) was distorted by a measuring script. The fair before and after numbers are in the report, section 7.
- Parts per gun in first person: 57–117.
- Map cameras (eye, yaw step of 22.5°, pitch +3°, fov 70):
  Canal Dorato Day -22.0,5.6,-66.0 dir4 · Khan al-Hareer Day 44.0,5.1,-110.0 dir12 · Iron Loop Day -22.0,5.7,-55.0 dir4 · Kitsune Alley Night -11.0,5.6,-11.0 dir4
- Gun line-up camera: 20 guns, 4 per row, (0,496.6,-11) looking at (0,496.5,0), fov 50.

## Order
1 walk/run · 2 guns · 3 materials/lighting · 4 loadout · 5 attachments · 6 previews · 7 other UI · 8 optimise · 9 full test and report

## Result
All nine steps done. Report: [../OVERHAUL_REPORT_2026-12-25.md](../OVERHAUL_REPORT_2026-12-25.md). Not published.
