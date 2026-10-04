# Traversal rooms

The main game now opens the gunless beat-dash campaign described in [PLAYTEST.md](../../PLAYTEST.md). Campaign sessions override these experimental settings: all living enemies can be targeted, clicking uses the beat gate, the gun is hidden, and Space only jumps. The second room has a shorter gap and the final gauntlet landing is broader for this route.

Mouse look now stays horizontal in every room; elevated locks drive upward travel. MainTesting, all traversal rooms and THE BOX share the same noir world material and environment.

The notes below describe the earlier standalone F6 experiments, including their shooting and free-air-dash controls. Their old room-2 failure comparisons no longer apply to the shortened layout.

# Enemy traversal greyboxes

Run `traversal_01_basic_hook.tscn` in Godot (F6).  Exits advance through all five rooms; the last exit uses the existing victory screen.

Controls: WASD movement, mouse aim, Space jump, right mouse hook / release, left mouse shoot. Rooms 2 and 5 also allow one Space air dash, refreshed on landing. F5 restarts; 1–5 selects a room. Escape uses the existing pause menu. Set `show_debug = false` on the room to hide the trial labels.

| Scene | Main question |
| --- | --- |
| `traversal_01_basic_hook.tscn` | Can one enemy carry the player across a forgiving gap? |
| `traversal_02_hook_dash.tscn` | Can release momentum combine with an air dash across a longer gap? |
| `traversal_03_hook_chain.tscn` | Can the player acquire three successive anchors across a void? |
| `traversal_04_vertical.tscn` | Can upward aiming and hook momentum climb three tiers? |
| `traversal_05_gauntlet.tscn` | Can shooting, hooking, steering and dashing form one route? |

## Reused systems and small additions

All rooms instance the existing player and melee/shooter enemies. `traversal_room.gd` configures the experiment, auto-starts the HUD and disables the dynamic enemy director. Anchors remain suspended, using the shared enemy sprite-facing code; gauntlet shooters retain their attacks and suppression. The reusable `scenes/playtest/level_exit.tscn` loads the next room. `reset_hazard.tscn` is a reusable player-only red lava / void area; it reloads directly instead of applying damage, so hook invulnerability cannot bypass it. Falling below the area also resets. Normal combat death in these rooms restarts directly.

Inspection found that this checkout had beat-gated hook-smashes, but its left-click action no longer performed ordinary shots; it also lacked manual release, a free air dash, and vertical mouse aiming (since removed to restore the level horizon). The player's opt-in `traversal_test_mode` enables those small paths only in these rooms. Right mouse uses the existing lock finder and hook movement without the rhythm gate. Space jumps even with a lock; in rooms 2 and 5, airborne Space applies a horizontal dash. Original arenas keep their current behavior.

Movement constants retained: 20 m hook range, 38 m/s hook travel, 26 m/s automatic exit impulse, 0.5 s exit slide. Test-mode dash speed is 42 m/s, with the existing slide damping. Mouse pitch now stays at zero. Targeting retains the existing 12 degree horizontal / 35 degree vertical cone, 2 degree retention bias, on-screen check and occlusion test. No crosshair was added. The existing lock bracket is white for a living anchor and amber for a hookable corpse.

Rooms 1–4 start with staggered anchors. Gauntlet enemies have two health: one ordinary shot staggers them, another kills them. `corpse_hook_grace = 2.0` holds the death sprite without collision or attacks, allowing corpse acquisition / continued flight for two seconds. Hook impact consumes an anchor, so it cannot be hooked repeatedly or count another kill. Grace defaults to zero outside these experiments. Enemy death is now guarded against duplicate calls.

Manual release originally restored enemy body collision and stopped the player against the anchor. Traversal-mode players pass through enemy bodies after release; existing shot and hurtbox damage remain active. Recovery platforms are broad and the chain's third anchor is offset to avoid hiding behind the first.

## Validation and remaining feel questions

Physics-driven checks traverse every room to its exit using the existing lock finder, hook controller and movement input. They check room 2 hook-only and late-release-only failure versus jump/release-plus-dash success, three-hook chaining, the vertical climb, shot-to-stagger, shot-to-corpse, corpse traversal / consumption / expiry, duplicate kill prevention, and lava reset within five physics frames. Runtime views were inspected for route and HUD readability. These checks aim the camera programmatically, so they establish route feasibility, not mouse-control feel or whether the mechanic is fun.

The gauntlet route redirects the dash toward each landing platform; blindly dashing along the previous hook vector can overshoot sideways. The human playtest target is roughly 10–20 seconds; human completion times are unmeasured. The player retains the existing 0.5-second slide damping and then quickly returns toward normal movement speed. That makes fast reacquisition important and limits steering during the slide. Gauntlet enemies need an aimed hitscan shot before the hook bracket appears; that first-shot readability still needs human feedback. Corpse grace is deliberately short: after two seconds a missed anchor can require a restart. Room 2 is initially the most timing-sensitive room; release near the enemy, then dash after a short coast. The experiments bypass beat gating, so their feel does not yet validate rhythm-constrained traversal.

Suggested playtest: replay each room several times and note accidental target selection, whether release/dash feels predictable, and how often the camera makes the next anchor hard to find. No success rate or fun claim is inferred from the scripted runs.
