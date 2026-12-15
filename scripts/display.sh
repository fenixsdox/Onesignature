#!/usr/bin/env bash
set -euo pipefail
export LIBGL_ALWAYS_SOFTWARE=1 GALLIUM_DRIVER=llvmpipe
if python3 -c 'import socket; socket.socket(socket.AF_UNIX)' 2>/dev/null; then
 exec xvfb-run -a -e /dev/stderr -s '-screen 0 1920x1080x24 +extension GLX -nolisten tcp' "$@"
fi
d=$(mktemp -d)
export XAUTHORITY=$d/auth
touch "$XAUTHORITY"
trap 'if [[ -n ${pid:-} ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" || true; fi; rm -rf "$d"' EXIT
n=$((200+RANDOM%1000))
export DISPLAY=127.0.0.1:$n
xauth add "$DISPLAY" . "$(python3 -c 'import secrets;print(secrets.token_hex(16))')"
Xvfb ":$n" -nolisten unix -nolisten local -listen tcp -auth "$XAUTHORITY" -screen 0 1920x1080x24 +extension GLX -noreset &
pid=$!
for i in {1..60};do kill -0 "$pid"; if xdpyinfo >/dev/null 2>&1;then "$@";exit;fi;sleep .1;done
exit 1
