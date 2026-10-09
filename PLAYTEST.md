# KILL BIT playtest

Run F5 to open the combat menu. START CAMPAIGN runs FIRST BLOOD and THE BOX.
Both stages retain shooting, enemy locking, hook-smash, health, ammunition,
collision, hazards and the combat HUD. FIRST BLOOD ends at its exit after the
room is clear; THE BOX ends when every enemy is dead.

WASD / arrows move. Mouse turns. Left click shoots or smashes a staggered locked
enemy. Space jumps or smashes a lock. Escape pauses and F5 retries the stage.
Touch uses MOVE / TURN, FIRE, JUMP and pause.

`./publish.sh --build-only` creates `build/web/index.html` and
`build/kill-bit-web.zip`. `./publish.sh` uploads to `avivajpeyi/kill-bit:html5`.
The Godot/Butler overrides are `GODOT_BIN` / `GODOT`, `BUTLER` and `ITCH_TARGET`.
Human combat balance, physical touch devices and audio comfort require playtests.

The parkour time-trial game is now a separate repository at `../parkour_game`.
