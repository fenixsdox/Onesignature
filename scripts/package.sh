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
cp "$apk" build/OneSignature_Import.apk
bt="$ANDROID_HOME/build-tools/36.1.0"
key="${ANDROID_DEBUG_KEY:-$HOME/.local/share/godot/keystores/debug.keystore}"
sign_apk() {
 "$bt/apksigner" sign --ks "$key" --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android --out "$2" "$1"
 "$bt/apksigner" verify "$2"
 "$bt/zipalign" -c -P 16 4 "$2"
}
sign_apk "$apk" build/OneSignature_Import.apk
python3 scripts/embed.py "$apk" .deps/embedded.zip
"$bt/zipalign" -f -P 16 4 .deps/embedded.zip .deps/aligned.zip
rm .deps/embedded.zip
sign_apk .deps/aligned.zip build/OneSignature.apk
rm .deps/aligned.zip
"$bt/apksigner" verify --verbose build/OneSignature.apk
"$bt/zipalign" -c -P 16 4 build/OneSignature.apk
"$bt/aapt" dump badging build/OneSignature.apk >logs/badging.txt
! grep -q 'android.permission.INTERNET' logs/badging.txt || exit 1
sha256sum build/OneSignature.apk
python3 scripts/verify_apk.py
