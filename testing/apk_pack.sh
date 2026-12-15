#!/bin/bash
set -eu
source scripts/env.sh
mkdir -p qa/v4 qa/screenshots/v4packed
python3 - <<'PY'
import zipfile
with zipfile.ZipFile("build/OneSignature.apk") as src,zipfile.ZipFile(".deps/pack-from-apk.zip","w") as out:
 for name in src.namelist():
  if name.startswith('assets/') and not name.endswith('.gguf'):out.writestr(name[7:],src.read(name))
PY
export XDG_DATA_HOME=$(mktemp -d)
timeout 80 bash scripts/display.sh bash -ec '
godot --main-pack "$PWD/.deps/pack-from-apk.zip" --position 0,0 --audio-driver Dummy --rendering-method gl_compatibility --resolution 1280x720 --quit-after 80 &
pid=$!
for i in {1..20};do
 sleep 1
 kill -0 "$pid" || break
 import -window root -crop 1280x720+0+0 +repage qa/screenshots/v4packed/menu.png
 if python3 -c "from PIL import Image;assert len(set(Image.open(\"qa/screenshots/v4packed/menu.png\").convert(\"RGB\").resize((64,36)).getdata()))>200" 2>/dev/null;then break;fi
done
wait "$pid"
' >qa/v4/packed.log 2>&1
