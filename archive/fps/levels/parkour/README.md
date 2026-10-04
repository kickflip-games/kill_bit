# Parkour time trials

Choose a course card on the **SWITCHBACK** main menu. All three courses use the
existing move, look, jump and grapple controls. The playable game now focuses on
parkour; FPS experiments remain in source for future work.

| Course | Layout | Timing |
| --- | --- | --- |
| **SWITCHBACK · LONG CIRCUIT** | Roughly 1.1 km: springs, rising bends, sky hairpin, beam cut and rhythm straight | Six checkpoints; `switchback_long_v2` |
| **RIPTIDE · SURF RUN** | Roughly 436 m: downhill drop, 52° V banks, diagonal transfer, offset bridge opening and exit rebound | Four checkpoints; `riptide_v1` |
| **SWITCHYARD · PRECISION RUN** | Roughly 387 m: alternating window openings, pillar slalom, low tunnel / high bank split, staggered bridge hops and a final right turn | Four checkpoints; `switchyard_v1` |

## Surf courses

RIPTIDE and SWITCHYARD opt into `player.surf_mode`. Momentum persists on landing;
shallow slopes accelerate downhill and steep banks slide. WASD/arrows steer,
mouse turns, Space jumps from floors, and the existing click or DASH input
acquires / releases an anchor. Backward input brakes; on touch, pull MOVE back.
Steer across the bank to adjust your line, then drop into the channel before a
gate. The wide lower routes support recovery with the same controls.

**RIPTIDE:** the start spring leads into a long descent. The first V channel has
alternating bank anchors and a continuous center keel. The next channel turns
right while descending. Before checkpoint 4, approach the bridge's opening on
the right; the walls block a straight grapple through the closed part. The final
spring is optional. Red below the track marks the fall zone at -34 m.

**SWITCHYARD:** steer toward each offset window, then weave around the pillars.
The split offers a left low tunnel or a right ramp and bank at 6 m. Both merge
before checkpoint 3. At the bridges, the narrow line rewards diagonal jumps with
momentum; a continuous outer lane and lower catch floor offer recovery. The final
wall requires a right turn rather than a diagonal grapple to FINISH. Fall recovery
starts below -12 m.

The courses are static, editable scenes: `riptide.tscn` and `switchyard.tscn`.
Surf drag is 0.03/s, steering acceleration 12 m/s², incoming momentum cap 32 m/s,
and jump impulse 5.5 m/s. Grapple flight, acquisition, release and the reduced
flight capsule reuse the existing system. Combat and SWITCHBACK keep their
existing movement profile.

## Movement feedback

The shared player adds `ParkourJuice` in the three parkour scenes. It handles
speed FOV (+14° maximum), lateral / turn / bank roll (7° maximum), a damped
landing dip, peripheral speed streaks and one-sample edge distortion. The aiming
center stays clear; the post-effect draws below the HUD. Controlled shader time
freezes with pause. Grapple scoring uses the neutral camera origin / view, so
presentation strength does not alter lock acquisition.

Jump, landing, spring, grapple, checkpoint and finish events feed a bounded
world-space CPU particle pool. Graphite dust reads against white floors; white
motes read against banks and the void. Checkpoint recovery clears old particles
and camera offsets. Finish bursts expire while the trail and screen effect stop.

**Effects strength** (0–100%) on the menu controls presentation only and persists
in `user://parkour_settings.cfg`. Zero restores the neutral camera and hides FX.
Course PBs remain in the existing save directory.

## SWITCHBACK — Long Circuit

Run `res://levels/parkour/parkour_trial.tscn` directly to select SWITCHBACK. The
familiar opening, right turn, wide/narrow split and recovery decks lead into an
approximately 840 m extension; the complete run is roughly 1.1 km.

### Course

- **Opening:** the original spring-to-anchor crossing and wide/narrow route split.
  Its old finish arch is now checkpoint 1.
- **Velocity drive:** broad runway and spaced anchors into checkpoint 2.
- **S climb:** linked rising bends from 3 m to 11 m, with optional anchors.
- **Sky hairpin:** wide sweeping turns, or a five-metre beam cut through the
  inside. Both lines pass checkpoints 3 and 4.
- **Downhill sweep:** descending bends return to 3 m before checkpoint 5.
- **Rhythm straight:** three directional springs cross generous landing islands.
  Low anchors allow extra speed/release choices. A lower catch deck and a
  continuous side lane provide recovery and merge before checkpoint 6.
- **Final sprint:** broad runway, two optional anchors, and FINISH.

White edges and dark floor arrows mark the route. White diamonds are reusable grapple
anchors. Spring arrows show the actual launch direction. Red below the track
marks the fall zone. No enemies or beat gate are needed for this course.

## Controls and timing

WASD/arrows move, mouse turns, Space jumps. Left/right click grapples the
bracketed anchor; click again to release. WASD steers after release or arrival.

**R** restarts the complete run, including while paused or at the finish.
**Backspace** returns to the latest checkpoint. Before the first checkpoint it
restarts from the beginning. Falling below the selected course's fall height
returns to the last checkpoint (-12 m for SWITCHBACK / SWITCHYARD; -34 m for
RIPTIDE). **Escape** opens the existing pause screen.

Touch controls reuse MOVE/TURN, DASH for grapple/release, and JUMP. RETRY restarts
and CHECKPOINT returns to the last gate. Checkpoint recovery clears held sticks
and resets grapple, velocity, capsule and spring entry latches.

Cross START to begin timing. All of the selected course's checkpoints must be crossed in order;
duplicate and out-of-order gates do not advance the run. The HUD shows speed in
km/h, completed checkpoints, the next sector, and checkpoint time differences
against the corresponding split of your personal best. Pause excludes time.

Checkpoint recovery marks the attempt **PRACTICE**. You can finish it, but it
cannot set a PB. R creates a clean attempt. Clean PBs and their matching cumulative
splits persist in `user://parkour_bests.cfg`, in the course sections listed above. Old
`switchback_v1` scores are preserved separately because the layout is longer.
Finish displays time, personal best, clean/practice status, retry and menu. Save
errors are displayed there.

## Implementation and tuning

The extension is static and editor-visible in `long_course.tscn`; no runtime
track-generation framework is required. Main roads are 18 m wide, the safe lane
is 12 m, and its return ramp is 16 m. Five new checkpoint gates and the finish
are 12 m tall to catch normal aerial routes.

Existing parkour movement remains unchanged: grounded speed 8 m/s, grapple pull
38 m/s, arrival 22 m/s, non-flight cap 32 m/s, jump 5.5 m/s, air acceleration
12 m/s², drag 0.12/s. Arrival uses the last travel heading and vertical fraction
0.4; early release preserves momentum up to the cap. Flight does not automatically
place the player on a landing. Ground momentum returns to the normal movement
profile after the 0.5 s exit slide. Grapple acquisition remains 26 m with 18°
horizontal / 40° vertical bounds and line-of-sight checks.

New chain springs use strength 24 and direction `(0, 0.42, -1)`. They preserve
65% of perpendicular horizontal momentum and trigger once per entry. Each has an
anchor approximately 21.6 m ahead/above it. Original springs and anchors retain
their existing tuning. Root Inspector fields retain fall height, acquisition
bounds and optional developer speed display.

## Validation — 2026-10-04

Movement feedback passed 36 checks in both Godot 4.8.dev6 and the Web export's
Godot 4.6 runtime. These cover real jump/landing and spring events, speed-based
camera effects, pause and retry cleanup, reduced effects, bounded particle
pools and unchanged grapple acquisition at the screen edges. A rendered
Compatibility check confirmed that the shaders leave the center clear and that
zero strength reproduces the original image. The course selector and active
speed effects were also rendered and inspected.

```sh
/path/to/Godot --headless --path . --script tests/validate_parkour_juice.gd --fixed-fps 60
```

New surf courses, actual player physics at fixed 60 Hz:

- Both complete safe routes crossed their four real Area3D gates and FINISH
  cleanly using movement inputs: 70 route, checkpoint, practice and retry checks.
- Controller probes passed 16 checks: downhill acceleration, steep-bank contact,
  boost retention on landing, braking, jumps, speed cap, wall collision and LOS.
- Four probes on RIPTIDE's actual banks passed nine checks. The capsules moved
  about 29 m in 1.5 s and retained roughly 19 m/s, within the 32 m/s cap.
- SWITCHYARD's high route and two narrow bridge hops passed 20 checks. Both jumps
  landed on their intended bridge with full capsules, without touching the catch
  floor; approach speeds were about 16–17 m/s.
- SWITCHYARD's five-anchor window chain passed 17 acquisition / flight / arrival
  checks, with no lintel contact or blocked-flight timeout after the clearance
  adjustment.
- The touch-mode safe-route run passed 72 checks, including synthetic CHECKPOINT
  and RETRY dispatch. Physical-device handling still needs a human playtest.

Rerun those checks with:

```sh
/path/to/Godot --headless --path . --script tests/validate_surf_movement.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_surf_courses.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_riptide_banks.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_switchyard_lines.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_switchyard_grapple.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_surf_courses.gd --fixed-fps 60 -- --mobile-controls
```

Test PB files are isolated from `parkour_bests.cfg` and removed after checks.

SWITCHBACK checks:

Godot 4.8.dev6 with the actual player capsule and physics:

- The complete extension's wide/safe route was walked through 27 centerline
  legs, crossing all six Area3D checkpoints and the actual finish cleanly.
- The beam cut was walked from checkpoint 3 through checkpoint 4.
- Held ordinary movement physically entered all three new spring triggers,
  landed through the chain, and reached checkpoint 6 and FINISH without falling.
- Representative drive, climb, sky, beam, downhill, chain and finish anchors
  passed actual angular/range/LOS acquisition, grapple flight and reusable arrival.
- All six checkpoint respawns settled on collision floors with full capsules,
  clear hook state and preserved checkpoint progress. Missing-gate finish,
  fall/practice recovery, pause timing and complete restart were checked.
- Clock tests passed: 10 tests / 127 assertions, covering order, splits,
  persistence, course-version separation and practice PB protection.
- Desktop route checks passed 83 assertions; the touch-mode pass adds one
  checkpoint-button assertion and tests RETRY through touch dispatch.
- Touch-mode synthetic dispatch checks RETRY/CHECKPOINT routing and clearing
  held sticks. This does not establish physical-device usability.

The route validation can be rerun with:

```sh
/path/to/Godot --headless --path . --script tests/validate_parkour_course.gd --fixed-fps 60
/path/to/Godot --headless --path . --script tests/validate_parkour_course.gd --fixed-fps 60 -- --mobile-controls
```

The course selector, opening, sky junction, RIPTIDE banks and SWITCHYARD route
split were rendered and inspected. A local Web export with Godot 4.6
Compatibility and matching templates succeeded. Both complete safe routes and
the four RIPTIDE bank probes also passed in that stable runtime.

These are controlled engine checks, not a human timed run. Human play should
judge route readability, shortcut difficulty, grapple-release timing and the
urge to retry. Web/touch frame rate and handling need device playtesting.
