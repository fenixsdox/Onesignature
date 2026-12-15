#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
bash setup.sh
source scripts/env.sh
mkdir -p build .deps/android logs qa/v4 reports
touch reports/.gdignore qa/.gdignore build/.gdignore
if [[ ! -f .deps/android/build.gradle ]]; then
 unzip -qo ~/.local/share/godot/export_templates/4.7.2.stable/android_source.zip -d .deps/android
fi
godot --headless --export-pack Android .deps/game.zip >logs/export.txt 2>&1
python3 scripts/stage.py
bash scripts/gradle.sh >qa/v4/gradle.log 2>&1
bash scripts/restage.sh >qa/v4/apk.log 2>&1
python3 testing/verify_delivery.py | tee qa/v4/delivery.log
bash testing/apk_pack.sh
