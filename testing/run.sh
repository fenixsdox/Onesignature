set -eu
mkdir -p logs
godot --headless --import >logs/import.txt 2>&1
for t in import core extended ui; do
 log="logs/$t.txt"
 if [ "$t" = import ];then log=logs/models.txt;fi
 timeout 45 godot --headless -s "testing/$t.gd" >"$log" 2>&1
 if grep -Eq 'SCRIPT ERROR|ERROR:|FAIL ' "$log";then cat "$log";exit 1;fi
done
timeout 50 godot --headless -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://testing/test_world.gd --ignoreHeadlessMode >logs/gdunit.txt 2>&1
godot --headless --quit-after 6 >logs/main.txt 2>&1
