set -eu
source scripts/env.sh
sha256sum -c qa/frozen.sha256
if [ "$1" = challenge ]; then sha256sum -c qa/challenge.sha256;fi
mkdir -p qa
export XDG_DATA_HOME=$(mktemp -d)
timeout 1250 godot --headless -s testing/bench_v3.gd -- "$1" >.deps/"$1"-run.log 2>&1
