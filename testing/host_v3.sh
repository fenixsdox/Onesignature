#!/bin/bash
set -eu
source scripts/env.sh
mkdir -p qa
export XDG_DATA_HOME=$(mktemp -d)
for id in import core extended guard ui integration extra;do
 timeout 105 godot --headless -s testing/$id.gd >qa/$id.log 2>&1 || { tail -20 qa/$id.log;exit 1; }
 ! grep -E 'SCRIPT ERROR|FAIL ' qa/$id.log || exit 1
 tail -4 qa/$id.log
done
timeout 110 godot --headless -s addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://testing --ignoreHeadlessMode >qa/gdunit.log 2>&1
