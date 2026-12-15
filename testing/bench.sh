set -eu
timeout 240 godot --headless -s testing/live.gd -- --test-output >logs/livereview.txt 2>.deps/reviewerr
