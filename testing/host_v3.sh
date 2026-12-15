#!/bin/bash
set -eu
source scripts/env.sh
mkdir -p qa/world
export XDG_DATA_HOME=$(mktemp -d)
for id in import state_v2 politics ui guard_v2;do
 timeout 105 godot --headless -s testing/$id.gd >qa/world/$id.log 2>&1 || { tail -20 qa/world/$id.log;exit 1; }
 ! grep -E 'SCRIPT ERROR|FAIL ' qa/world/$id.log || exit 1
 tail -4 qa/world/$id.log
done
timeout 110 godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://testing --ignoreHeadlessMode >qa/world/gdunit.log 2>&1
