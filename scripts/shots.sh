set -eu
source scripts/env.sh
export XDG_DATA_HOME=$(mktemp -d)
export OUT="$PWD/qa/screenshots/$1"
mkdir -p "$OUT"
timeout 700 bash scripts/display.sh godot --audio-driver Dummy --rendering-method gl_compatibility --resolution "${2:-1280x720}" -s testing/v4_shots.gd -- "${3:-}" >"$OUT/log" 2>&1
