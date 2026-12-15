#!/usr/bin/env bash
set -u
uname -a; df -h .; command -v free >/dev/null && free -h
for x in git curl unzip python3 cmake ninja java javac gcc g++ godot godot4 sdkmanager adb; do
  command -v "$x" || printf 'MISSING_OR_NOT_ON_PATH: %s\n' "$x"
done
printf 'ANDROID_HOME=%s\nANDROID_SDK_ROOT=%s\nJAVA_HOME=%s\n' "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "${JAVA_HOME:-}"
