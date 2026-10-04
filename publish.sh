#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-publish}" in
    --build-only) exec ./build_web.sh ;;
    --help|-h) echo "Usage: ./publish.sh [--build-only] (set ITCH_TARGET=account/game:channel to publish)"; exit 0 ;;
    publish) ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
esac
[[ -n "${ITCH_TARGET:-}" ]] || { echo "Set ITCH_TARGET to the parkour game's itch.io account/game:channel before publishing." >&2; exit 1; }
BUTLER="${BUTLER:-butler}"
if ! command -v "$BUTLER" >/dev/null 2>&1; then
    BUTLER="$HOME/.local/bin/butler"
fi
[[ -x "$(command -v "$BUTLER" || true)" ]] || { echo "Set BUTLER to your itch.io Butler executable." >&2; exit 1; }
# Retain the previous GODOT override spelling as well as GODOT_BIN.
export GODOT_BIN="${GODOT_BIN:-${GODOT:-}}"
./build_web.sh
"$BUTLER" push build/web "$ITCH_TARGET"
