set -eu
source scripts/env.sh
mkdir -p build .deps/android logs qa reports
touch reports/.gdignore qa/.gdignore
touch build/.gdignore
if [ ! -f .deps/android/build.gradle ]; then
 unzip -qo ~/.local/share/godot/export_templates/4.7.2.stable/android_source.zip -d .deps/android
fi
godot --headless --import >logs/import.txt 2>&1
godot --headless --export-pack Android .deps/game.zip >logs/export.txt 2>&1
python3 scripts/stage.py
bash scripts/gradle.sh
apk=$(find .deps/android/build/outputs/apk/standard/debug -name '*.apk'|head -1)
cp "$apk" build/OneSignature.apk
bt="$ANDROID_HOME/build-tools/36.1.0"
"$bt/apksigner" verify --verbose build/OneSignature.apk
"$bt/zipalign" -c -P 16 4 build/OneSignature.apk
"$bt/aapt" dump badging build/OneSignature.apk >logs/badging.txt
! grep -q 'android.permission.INTERNET' logs/badging.txt || exit 1
sha256sum build/OneSignature.apk
python3 scripts/verify_apk.py
