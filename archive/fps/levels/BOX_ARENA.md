# THE BOX / CLEAR THE ARENA

Main scene: `res://levels/box_arena.tscn`. This is a hand-authored 160 × 160 m
square combat arena (25,600 m²). The smaller `test_box.tscn` remains available.

The objective is to kill all 49 enemies, in any order. There is no destination,
finish stripe, section order, or split timer. The overlay shows enemies remaining
and elapsed time. The final kill freezes the timer, disables all hazards, and
opens the existing victory screen. F5 or Restart reloads enemies, hazards, and
objective state. Escape opens the existing pause menu.

The arena retains Space for jump or locked-target dash, beat timing, staggered
hook eligibility, and exit momentum. The dynamic enemy director is disabled.

## Layout

- Open crossing lanes and perimeter space allow circling and changing direction.
- Four corner balconies have 4.2 m high decks with walking ramps.
- The central platform is 6 m high, with two ramps and ground access underneath.
- Four taller blocks and four low covers break sightlines between enemy clusters.
- Enemy anchors are roughly 18 m apart on a seven-by-seven layout; two ground
  anchors move sideways to clear the central ramps. Walking and repositioning
  remain necessary as enemies move or cover obstructs a dash.

The five elevated enemies are sentries. Ground enemies mix sentries, strafers,
and rushers using the existing `box_enemy.gd` roles and damage rules:

| Role | Count | Behavior |
| --- | --- | --- |
| Sentry | 22 | Short local patrols and telegraphed ranged shots. |
| Strafer | 14 | Lateral movement and telegraphed ranged shots. |
| Rusher | 13 | Closes directly for melee; never fires. |

This arena has no navigation mesh: enemies use direct movement, collision, ledge
checks, and spawn leashes. They do not plan paths around cover.

## Hazards

Three existing spike beds remain, repositioned in the square arena. Four new
reusable moving spike balls sweep marked red floor lanes. Their white spikes and
rotation distinguish the balls from enemies. Each ball follows a smooth periodic
sweep with a different phase and an 8–9.5 second cycle. There is room to bypass
every lane; the balls deal damage rather than pushing or crushing the player.

`scenes/hazards/moving_spike_ball.tscn` exposes `half_travel`, `period_seconds`,
and `phase`. The root marks the sweep centre; `MovingBall` carries the visual and
player-only hurtbox. The red rail follows the full sweep width and damage radius.
The existing shared hurtbox owns all damage: one damage on entry, then at most
once per second while overlapping. Existing player dash immunity applies.
Hazards stop while paused and on victory.

## Validation

- Main launch has no reported run errors; it starts with 49 enemies remaining.
- Walked the east–west and north–south crossing lanes through the arena, including
  under the central platform.
- Climbed all four corner ramps and both central ramps completely onto their decks.
  Central ramp upper edges were raised after a live traversal exposed a snag.
- Confirmed moving-ball contact damage (two damage during 1.5 seconds of sustained
  overlap), and no ball movement while paused.
- Confirmed reaching the far edge does not win; one kill leaves 48, and 48 kills
  leave one. The final actual enemy death opens “You Won”, leaves zero enemies,
  freezes elapsed time, and disables hazard monitoring.
- A fresh run restores 49 enemies and active hazards.
- Inspected a rendered overhead view of the square layout.

Traversal and objective checks used controlled runtime state. They establish
mechanical behavior, not combat balance or human dash-chain quality. The larger
space, enemy density, and hazard timing still need a human playtest.
