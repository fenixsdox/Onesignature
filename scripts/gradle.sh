set -eu
source scripts/env.sh
cd .deps/android
bash gradlew --no-daemon --max-workers=2 -Dorg.gradle.jvmargs=-Xmx1536m -Pkotlin.compiler.execution.strategy=in-process -Pexport_version_code=5 -Pexport_version_name=4.0 -Pexport_enabled_abis=arm64-v8a -Pexport_package_name=game.onesignature.living -Pperform_zipalign=true -Pperform_signing=true assembleStandardDebug
