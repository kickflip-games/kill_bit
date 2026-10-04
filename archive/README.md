# Archived FPS project

`fps/` preserves the source and assets that existed before the parkour-only
cleanup on 2026-10-04. It includes enemies, weapons, ammunition, pickups, health
and damage, blood and decals, combat levels, the campaign and beat prototypes,
and their original shared player, HUD, managers and editor dependencies.
Shared parkour files are also copied into the snapshot so its original resource
paths retain their context. The active versions live outside this folder.

The parent `.gdignore` excludes this archive from Godot's resource scan. Both Web
export paths explicitly exclude it, and `build_web.sh` omits it from staging.
Nothing here is loaded by SWITCHBACK.

`fps/snapshot_manifest.json` records the original paths, byte sizes and SHA-256
hashes. `retired_paths.json` lists the FPS files removed from the active tree
after their archived copies were verified. Pre-existing deleted files and import
caches were not reconstructed.

To resume FPS work, copy `fps/` outside this project and open that copy as a
separate Godot project. Run `levels/box_arena.tscn` as a custom scene for the
combat prototype; the snapshot's title menu was already oriented toward parkour.
The copied project includes its original publishing script and target. Choose a
destination deliberately before publishing a restored project.

`builds/` contains the previous Web ZIP, which still bundled FPS resources. The
current parkour build is `build/switchback-web.zip` in the main project.
