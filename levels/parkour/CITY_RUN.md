# VEILRUN · City Run

`MainCityRun.tscn` is the primary continuous course. One player and shared clock
serve seven modular geometry scenes under `CitySections`. The roughly 2.1 km
safe roof route has six invisible sector boundaries, short reconnecting braids,
lower catches, architectural pull fixtures and a downhill finish. The original
four courses remain under **COURSE STUDIES** for comparison.

## Reuse and rebuild

The existing player, camera, HUD, mobile router, attraction solver, air control,
reusable anchors, one-entry springs, clock, recorder and presentation systems are
extended. The city reuses Veilrun's sky, slate/brick/stone/iron materials, texture
provenance and spatial mesh-bake helpers. It does not instance four complete
course roots or import archived FPS systems.

All seven new geometry modules are rebuilt as city architecture. Eaves and
braids derive from Veilrun, 52° bank mechanics from Riptide, offset chimney apexes
from Switchyard, and aerial elevation, springs and a real 180° hairpin from
Switchback. The original course collision/fixture signatures remain unchanged.
Their controls use the new hold input; the old programmatic request API remains
available to validation tools.

## Sectors and racing lines

The times below are the ordinary-input engine route, with no position or velocity
replacement during the complete run. They are a conservative scripted baseline,
not measured human sector distributions or an expert time. The first competent
human-run design target remains 180–360 seconds.

| Order | Sector | Safe guide length | Scripted sector | Movement purpose and alternatives |
| --- | --- | ---: | ---: | --- |
| 1 | The Eaves | 272.5 m | 35.500 s | Broad roof flow and early pull timing; raised ridge braid and lower eave catch reconnect before Chimney Row. |
| 2 | Chimney Row | 259.4 m | 35.650 s | Offset stacks reward tighter apexes; wider central lines and a low side roof support recovery. |
| 3 | Blackglass Descent | 272.9 m | 34.967 s | Descending factory roofs and 52° banks store speed; a broad keel and lower factory roof return carry missed bank lines onward. |
| 4 | The Underway | 244.9 m | 33.033 s | Left/right sign brackets, canopy choice and a steam pressure launch; raised canopy braid and lower alley line merge before the bell quarter. |
| 5 | Bellmaker's Turn | 400.4 m | 55.200 s | Broad 180° roof hairpin around a bellhouse; outer bell pull bends an airborne line, lower arc catches misses, narrow inner bridge cuts across the approach. |
| 6 | The High Ward | 296.8 m | 41.050 s | Rising roof/balcony chain toward the spire; lower service balconies and an inner higher braid give short alternatives. |
| 7 | The Long Fall | 364.0 m | 45.267 s | Descending roofs, pressure ridge and crane pulls aim toward paired finish towers; a lower roof sequence catches missed transfers. |

The safe route is continuous, with broad contact surfaces rather than mandatory
precision gaps. Braids last roughly 5–15 seconds at useful racing speed and
return before the next boundary. Faster airborne lines can skip landings and
preserve speed into the following sector. The final safe guide winds through
364 m; a direct aerial guide is about 290 m. That geometric difference is not a
guaranteed time saving.

Ninety-five pull points use actual iron rings on weather vanes, chimney caps,
roof braces, hanging signs, bell beams, balcony brackets and crane arms. Their
supports change by district. Anchor aim colliders stay fixed; ornamental supports
do not add body snags. Large chimney/bell/spire masses retain simple collision.
Timing areas have no visible race frames, arrows or floating labels. The two
pressure launchers hide the inherited spring marker art during normal play.

## Input and assistance

Main-city mouse and touch aim turn horizontally; manual camera pitch is locked.
Jump, gravity, sloped collision and anchor attraction still move the body in
height. Elevated fixtures remain available inside the neutral view and vertical
acquisition bounds, so approaching them early still matters. The Veilrun rooftop
comparison retains its manual vertical look.

Hold either mouse button or touch PULL to acquire a valid fixture. Let go to
immediately stop attraction and retain the current velocity within the cap.
There is no physical-input toggle or polling that reacquires after auto-release.
Another pull requires lifting the held input and pressing again. Pause, focus
loss, recovery and finish cancel held inputs and jump windows.

Auto-release uses the existing collision-free swept arrival and actual closest
pass after approach. Wider passes use the release cue. Initial movement away
from a new fixture may turn toward it before the approach guard arms. Stalled
collision and maximum duration also end attraction. Collision-projected tangent
survives; release adds no synthetic boost. Nearby overhead fixtures at high
speed can release before providing much lift, so approach angle still matters.

Targeting keeps the real range, cone, neutral base-frustum and LOS gates. Aim
remains the main score; movement alignment and useful future trajectory provide
small tie-break preferences. Valid-lock retention reduces flicker without
extending acquisition through a wall or outside the frustum. Camera roll, dip
and speed FOV do not change accepted targets.

Space and touch JUMP use coyote time and buffering, including the landing
collision tick. Jump preserves horizontal velocity and any stronger upward
launch already present. Walkable roof slopes are tested; steep surf banks retain
their wall-slide classification, with the keel and pull fixtures available as
route choices. The city flow probe verifies transfer into the next bank.

| Parameter | Main-city value | Purpose |
| --- | ---: | --- |
| Pull acceleration | 72 m/s² | Adds attraction to incoming momentum. |
| Tangent retention | 1.0 | Retains the current lateral component. |
| Upward scale | 1.1 | Modest upward pull assistance. |
| Arrival radius | 1.8 m | Ends a close actual swept pass. |
| Maximum pull | 2.8 s | Bounds an unhelpful hold. |
| Speed cap | 32 m/s | Bounds total velocity. |
| Range / cone | 30 m / 20° horizontal / 42° vertical | Forgiving acquisition with LOS and base view checks. |
| Valid-lock retention | 2° | Stabilizes a valid selected fixture. |
| Movement / useful-arc score | Up to 0.75° / 0.5° | Small target-ordering preferences. |
| Coyote / jump buffer | 0.12 s / 0.14 s | Forgives late edge and early landing presses. |
| Jump minimum upward velocity | 5.5 m/s | Keeps stronger upward momentum. |
| Practice entry speed | 12 m/s after boundaries | Recreates a moving sector entry. |
| Major-fall recovery height | −36 m | Allows lower catches before checkpoint recovery. |

## Timing and practice

Six direct-root `Checkpoint1`–`Checkpoint6` Area3Ds carry `checkpoint_id`,
`sector_name`, `order_index` and world `initial_velocity`. Their child `Respawn`
marker is the authoritative position and facing, beyond the trigger on a clear
surface. `PlayerSpawn` provides the opening entry. All braids reconnect before
their sector's outgoing boundary, so they share ordered timing.

The compact HUD shows total/PB, current sector, sector elapsed/best and km/h.
Boundary feedback briefly shows sector time, sector PB difference and cumulative
run difference when available. READY controls disappear during a run.

R retries the current sector in place, retaining total elapsed and completed
boundaries while resetting that sector's timer and marking the run PRACTICE.
Shift+R and the full retry button recreate a clean READY run. R at the finish
also starts a fresh full run. Comparison courses retain R for full retry.
Recovery resets held input, hook force, reuse cooldown, capsule, camera, particles
and spring entry latches. There is no practice-selection menu yet; the checkpoint
data already supports later sector selection with realistic entry conditions.

The new identity is `veilrun_city_v1` in `user://parkour_bests.cfg`. Independent
sector records live in `veilrun_city_v1:sectors`, separate from the cumulative
splits belonging to one complete PB. They save only on a clean finish; a slower
clean full run may improve a sector. Artificial practice entries cannot save
either record. Bounded recordings remain eligible only for clean saved full-run
improvements. Existing course IDs, saves and presentation preferences remain
intact. Background music stays off; short movement feedback still uses SFX.

## Authoring and reproduction

`tools/build_main_city.py` defines route points, braided lines, fixture supports,
landmarks and static dressing. It writes `assets/main_city/route_manifest.json`
and seven spatially batched dressing scenes. `tools/export_main_city.gd` uses
Cyclops' ConvexVolume, CyclopsBlock and official scene exporter, retaining editable
blocks in `tools/city_authoring/MainCityCyclops.tscn`. The runtime scene contains
ordinary meshes and convex bodies with no Cyclops dependency. Editor interaction
itself is separate from this scripted authoring/export check.

From the project root, with a Godot 4 executable:

```sh
python3 tools/build_main_city.py
godot --headless --path . --editor --quit
godot --headless --path . --script tools/export_main_city.gd
godot --headless --path . --script tests/validate_main_city_geometry.gd --fixed-fps 60
godot --headless --path . --script tests/validate_main_city_geometry.gd --fixed-fps 60 -- --braids-only
godot --headless --path . --script tests/validate_main_city_flow.gd --fixed-fps 60
godot --headless --path . --script tests/validate_sector_retry.gd --fixed-fps 60 -- --city
godot --headless --path . --script tests/validate_grapple_click.gd --fixed-fps 60
godot --headless --path . --script tests/validate_movement_assistance.gd --fixed-fps 60
godot --path . --script tests/render_main_city.gd --resolution 1280x720
./build_web.sh
```

Tests use process-specific score paths. See the shared course guide for existing
air, surf, hook-pass, clock, presentation and comparison-course regression probes.
Main-city snapshots are under `build/main_city_previews`; Web output is
`build/web/index.html` and `build/switchback-web.zip`. Building does not publish.

## Evidence and remaining tuning

The ordinary-input full safe route reached a clean finish in 280.667 seconds
(4:40.667), with 2,092.133 m of actual body travel. Authored route length is
2,110.894 m; trigger offsets account for part of the difference. Separate seeded
flow probes exercise production hold/release input, bank contacts, upward pulls
and the final launch; they are not a complete expert run. Jump assistance and
actual closest-pass release are checked independently at 30/60/120 Hz. The full
authored city baseline is a 60 Hz equivalent engine check.

The final geometry harness passes 95 checks, including 2,668 capsule support and
shoulder samples, all 95 fixture approach/LOS checks and six moving practice
entries. A separate 112-check run traverses all 11 braids from independently
seeded entries using ordinary movement. The five city flow probes pass 37 checks
at each of 30, 60 and 120 Hz. Opening, bell, spire and final ridge/pull probes
reach actual roof landings; Blackglass establishes sustained bank contact and
bank-to-bank transfer. Hold input passes 61 checks, jump assistance 26 per rate,
closest-pass release 52 per rate, main-city sector retry 72, and comparison city
preservation 65. The original four geometry signatures remain unchanged. Real
save files are byte-identical after the city flow tests.

Presentation-only invariants pass 40 juice and 22 feedback checks. Seven fresh
1280×720 native Compatibility views were inspected, with 159–465 draw calls and
17,425–36,446 rendered primitives across these static views. Their 102–145 FPS on
an Apple M4 Pro is desktop snapshot evidence; it does not establish Web/mobile
performance. City dressing contains 62,274 triangles in 249 spatial batches,
without local dynamic lights.

The stable Godot 4.6 Web build passes import/export diagnostics, ZIP integrity
and a mounted-pack audit: 1,490 resources, no archived FPS/tests/tools/editor
addons, and the main city instances without Cyclops. A fresh local in-app browser
smoke check opens the city, pauses, uses R from pause to enter opening PRACTICE,
and uses Shift+R to return to clean READY. Chromium pointer capture reports an
error in that browser, so mouse-look, a complete browser run and browser input
feel remain unverified. The build has not been published.

The offline Cyclops exporter retains a ConvexVolume reference-cycle warning at
process teardown. Runtime geometry, braid, input and packaged-scene checks are
clean; the authoring warning is separate from runtime dependencies.

The opening has deliberately generous running roofs and may feel too repetitive
after learning the first pull. The high ward's service ascent is forgiving and
may need a stronger reason to choose each braid. Bell exit setup matters: aiming
straight at a distant exit can cut inside the roof edge; a broad roof arc remains
available. Final airborne shortcuts need human timing to establish whether their
rewards outweigh recovery time. Good next shortcut candidates are a chimney
cross-roof cut, an earlier bell release linking directly into the high ward, and
a spire-to-final crane chain. They should follow measured player lines.

Human first-run readability, controller comfort, expert time savings and physical
mobile/browser FPS remain unverified. Static native Compatibility snapshots
establish appearance and rendering diagnostics, not a complete device playtest.
Medals for the main city are intentionally unset until human times are measured.
