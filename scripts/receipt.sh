set -eu
source scripts/env.sh
apk=build/OneSignature.apk
bt="$ANDROID_HOME/build-tools/36.1.0"
"$bt/apksigner" verify --verbose --print-certs "$apk"
"$bt/zipalign" -c -P 16 4 "$apk"
echo "zipalign -P 16 OK"
"$bt/aapt" dump badging "$apk" | grep -E '^package:|native-code|screen.landscape'
nm -D .deps/arm/libsignature.so |grep 'Java_game_LocalAI'
sha256sum "$apk"
python3 scripts/verify_apk.py
