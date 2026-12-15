set -eu
source scripts/env.sh
mkdir -p "$ANDROID_HOME"/{cmdline-tools,build-tools,platforms,ndk}
unpack_sdk(){
 if [ ! -d "$2" ];then
 mkdir -p .deps/stage
 unzip -qo ".deps/$1" -d .deps/stage
 mv .deps/stage/* "$2"
 fi
}
unpack_sdk commandlinetools-linux-13114758_latest.zip "$ANDROID_HOME/cmdline-tools/19.0"
unpack_sdk platform-36_r02.zip "$ANDROID_HOME/platforms/android-36"
unpack_sdk build-tools_r36.1_linux.zip "$ANDROID_HOME/build-tools/36.1.0"
unpack_sdk platform-tools_r37.0.3-linux.zip "$ANDROID_HOME/platform-tools"
unpack_sdk android-ndk-r29-linux.zip "$ANDROID_HOME/ndk/29.0.14206865"
"$ANDROID_HOME/cmdline-tools/19.0/bin/sdkmanager" --sdk_root="$ANDROID_HOME" --list_installed
