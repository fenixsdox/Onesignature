set -eu
timeout 240 godot --headless -s testing/live.gd -- --test-output >logs/inference_release.txt 2>.deps/finalerr
