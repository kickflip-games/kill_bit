# SWITCHBACK parkour playtest

Run the project (F5) and choose SWITCHBACK, RIPTIDE or SWITCHYARD on the title menu.
Each course has its own clean-run personal best, ordered checkpoints, practice
recovery, full retry and finish screen. The menu now leads directly into parkour.

## Controls

- WASD / arrows move; mouse turns horizontally.
- Click grapples the bracketed anchor; click again releases. Right click also
  grapples / releases. Space jumps from floors. Steer after release or arrival.
- In the surf courses, backward input brakes retained momentum.
- R restarts the complete run. Backspace returns to the latest checkpoint and
  marks the attempt PRACTICE. Falls also recover at the latest checkpoint.
- Escape pauses. Pause excludes time; retry and main menu remain available.

Mobile Web uses MOVE / TURN sticks, DASH for grapple / release, JUMP, RETRY,
CHECKPOINT and II for pause. Pull MOVE backward to brake. Landscape orientation
gives the controls more room; `-- --mobile-controls` previews their layout.

## Movement feedback

Effects build above normal running speed. Peripheral streaks and wind motes show
acceleration; field of view widens, and the camera leans with lateral motion,
turns and surf banks. A small screen warp affects the world edges while keeping
the center and HUD clear. Jump, landing, spring, grapple and gate events produce
short particle bursts. Landing and takeoff add a damped camera dip.

**Effects strength** on the menu scales camera motion, particles and screen
effects. Zero gives a neutral camera and no movement FX. This setting persists
locally and does not change speed, steering, jumping, grapple acquisition or
timing. Returning to a checkpoint clears effects; pause freezes their animation.

Useful feedback: is the sense of speed clear, do turns and landings feel good,
and can you still read the next obstacle at full speed? Compare a run at 100%
with a lower effects setting. Device performance and comfort need human play.

## Build and share

`./build_web.sh` creates `build/web/index.html` and
`build/kill-bit-playtest-web.zip`. It uses installed Godot 4.6 Compatibility and
matching Web templates, or `GODOT_BIN`, from an isolated staging copy. The build
does not upload anything.

To preview, run:

```sh
python3 -m http.server 8765 --bind 127.0.0.1 --directory build/web
```

Open http://127.0.0.1:8765 and click or tap a course to start audio. Desktop play
captures the mouse; mobile Web uses touch controls. Publishing remains an
explicit separate action through the existing `publish.sh` / itch.io workflow.

The internal application name and ZIP filename stay `Kill Bit` to preserve
existing saves and build tooling. FPS scenes remain in source for future work.

## Validation

See [the course guide](levels/parkour/README.md) for physics route checks and
rerun commands. Movement feedback is checked separately for its camera limits,
event triggers, bounded particle pool, zero-strength behavior, pause and reset.
Shaders are rendered in Compatibility mode, including a pixel comparison that
checks zero distortion and the clear aiming region. These checks establish
technical behavior; human runs judge handling, readability and device feel.
