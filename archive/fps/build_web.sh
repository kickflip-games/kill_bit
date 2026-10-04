#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# Build with the installed stable runtime and matching Web templates.
# Set GODOT_BIN to override the executable (its export templates must match).
if [[ -z "${GODOT_BIN:-}" ]]; then
    stable_runtime="$HOME/Library/Application Support/Godot/app_userdata/Godots/versions/Godot_v4_6-stable_macos_universal/Godot.app/Contents/MacOS/Godot"
    if [[ -x "$stable_runtime" ]]; then
        GODOT_BIN="$stable_runtime"
    elif command -v godot >/dev/null 2>&1; then
        GODOT_BIN="$(command -v godot)"
    elif command -v godot4 >/dev/null 2>&1; then
        GODOT_BIN="$(command -v godot4)"
    else
        echo "Set GODOT_BIN to a Godot executable with matching Web export templates." >&2
        exit 1
    fi
fi

mkdir -p build/web build/staging
find build/web -maxdepth 1 -type f -delete
# An isolated export checkout keeps the desktop editor's import cache intact.
rsync -a --delete --exclude '.git/' --exclude '.godot/' --exclude 'build/' \
    --exclude 'addons/godot_ai/' --exclude '_*validation*' ./ build/staging/
python3 - "$GODOT_BIN" <<'PY'
from pathlib import Path
import re, subprocess, sys
p = Path('build/staging/project.godot')
s = p.read_text()
s = re.sub(r'^_mcp_game_helper=.*\n', '', s, flags=re.M)
s = re.sub(r'^enabled=PackedStringArray\(.*\)$', 'enabled=PackedStringArray()', s, flags=re.M)
s = s.replace('Log="*uid://b4w2rvoel3ush"', 'Log="*res://addons/logger/logger.gd"')
s = s.replace('FXManager="*uid://dm5hgv1id1wd0"', 'FXManager="*res://scenes/FXs/FXManager.tscn"')
version = subprocess.check_output([sys.argv[1], '--version'], text=True).strip()
match = re.match(r'(\d+\.\d+)', version)
if match:
    s = re.sub(r'config/features=PackedStringArray\(.*\)', f'config/features=PackedStringArray("{match[1]}", "GL Compatibility")', s)
p.write_text(s)
# Keep the share build independent of ignored local export presets.
Path('build/staging/export_presets.cfg').write_text('''[preset.0]
name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter="addons/godot_ai/*,build/*"
script_export_mode=2
[preset.0.options]
variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=false
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
progressive_web_app/enabled=false
''')
# These decal pools are initialized at runtime. Drop editor-version GPU buffers
# so the stable Compatibility renderer allocates its own matching layout.
for name in ['scenes/weapons/compat_bullet_decals.tscn', 'scenes/FXs/blood_decal/blood_decal_manager.tscn']:
    scene = Path('build/staging') / name
    scene.write_text(re.sub(r'^buffer = PackedFloat32Array\(.*\)\n', '', scene.read_text(), flags=re.M))
print('Export runtime:', version)
PY
"$GODOT_BIN" --headless --path build/staging --editor --quit > build/import.log 2>&1
"$GODOT_BIN" --headless --path build/staging --export-release Web ../web/index.html > build/export.log 2>&1
if [[ ! -s build/web/index.html || ! -s build/web/index.wasm || ! -s build/web/index.pck ]]; then
    echo "Web export incomplete. Inspect build/import.log and build/export.log." >&2
    exit 1
fi
python3 - <<'PY'
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED
with ZipFile('build/kill-bit-playtest-web.zip', 'w', ZIP_DEFLATED) as archive:
    for file in sorted(Path('build/web').iterdir()):
        if file.is_file(): archive.write(file, file.name)
print('Ready: build/kill-bit-playtest-web.zip')
PY
