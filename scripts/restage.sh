#!/usr/bin/env bash
# Reuse a Gradle-built shell only when the Android/Kotlin/native sources are unchanged.
set -euo pipefail
source scripts/env.sh
base=.deps/android/build/outputs/apk/standard/debug/android_debug.apk
bt="$ANDROID_HOME/build-tools/36.1.0"
key="$HOME/.local/share/godot/keystores/debug.keystore"
mkdir -p "$(dirname "$key")" build qa/world
if [[ ! -f $key ]];then
 keytool -genkeypair -keystore "$key" -storepass android -alias androiddebugkey -keypass android -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000
fi
cmp native/LocalAI.kt .deps/android/src/main/java/game/LocalAI.kt
cmp .deps/arm/libsignature.so .deps/android/libs/debug/arm64-v8a/libsignature.so
"$bt/aapt" dump badging "$base" > logs/base.badging
grep -q "name='game.onesignature.living'" logs/base.badging
godot --headless --import >logs/import.txt 2>&1
godot --headless --export-pack Android .deps/game.zip >logs/export.txt 2>&1
python3 scripts/stage.py
python3 - "$base" <<'PY'
import sys,zipfile,re
from pathlib import Path
src=Path('.deps/android/src/main/assets')
with zipfile.ZipFile(sys.argv[1]) as z,zipfile.ZipFile('.deps/restaged.apk','w') as new:
 assert z.read('lib/arm64-v8a/libsignature.so')==next(Path('.deps/android/build/intermediates/stripped_native_libs').glob('standardDebug/*/out/lib/arm64-v8a/libsignature.so')).read_bytes()
 for entry in z.infolist():
  if re.fullmatch(r'META-INF/(MANIFEST\.MF|[^/]+\.(?:SF|RSA|DSA|EC))',entry.filename,re.I):continue
  if entry.filename.startswith('assets/'):continue
  data=z.read(entry)
  entry.extra=b''
  new.writestr(entry,data)
 for f in sorted(src.rglob('*')):
  if f.is_file():new.write(f,'assets/'+str(f.relative_to(src)),compress_type=zipfile.ZIP_DEFLATED)
PY
sign() {
 "$bt/zipalign" -f -P 16 4 "$1" .deps/aligned.zip
 rm "$1"
 "$bt/apksigner" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out "$2" .deps/aligned.zip
 rm .deps/aligned.zip
 "$bt/apksigner" verify "$2"
 "$bt/zipalign" -c -P 16 4 "$2"
}
sign .deps/restaged.apk build/OneSignature_Import.apk
python3 scripts/embed.py build/OneSignature_Import.apk .deps/embedded.zip
sign .deps/embedded.zip build/OneSignature.apk
bash scripts/receipt.sh
