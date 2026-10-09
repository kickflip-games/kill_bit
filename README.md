# KILL BIT

[![KILL BIT cover](docs/marketing/killbit-cover.png)](https://avivajpeyi.itch.io/kill-bit)

A fast Doom-style FPS with billboard enemies, shooting, enemy target locks,
hook-smashes, health, ammunition, pickups and a black-and-white world with red
blood accents. Start the two-stage combat campaign or choose FIRST BLOOD / THE BOX.
Shoot to stagger an enemy, then lock and click again to smash through it.

WASD / arrows move, mouse turns, left click shoots or smashes a locked enemy,
Space jumps or smashes a lock, Escape pauses, and F5 retries the stage.
The gun, health and ammunition HUD stay visible during combat. Touch FIRE and
JUMP use the same combat actions.

The parkour courses, city assets, clocks, records, movement solvers and editor
source moved to `../parkour_game`, maintained in
[`kickflip-games/veilrun_parkour`](https://github.com/kickflip-games/veilrun_parkour).

`./publish.sh --build-only` builds `build/web/index.html` and
`build/kill-bit-web.zip` using an isolated staging project.
`./publish.sh` builds and uploads to [Kill Bit](https://avivajpeyi.itch.io/kill-bit).
Set `GODOT_BIN` (or `GODOT`), `BUTLER` or `ITCH_TARGET` to override the defaults.
Godot and Web export templates must match. The builder defaults to the installed
Godot 4.6 stable runtime and fails on import or script errors.
