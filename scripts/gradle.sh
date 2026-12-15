set -eu
source scripts/env.sh
cd .deps/android
bash gradlew --max-workers=3 -Pexport_version_code=3 -Pexport_version_name=3.0 -Pexport_enabled_abis=arm64-v8a -Pexport_package_name=game.onesignature.offline -Pperform_zipalign=true -Pperform_signing=true assembleStandardDebug
