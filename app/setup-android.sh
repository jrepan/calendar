#!/usr/bin/env bash
# Sets up the Android app. Safe to re-run. First install:
#   sudo pacman -S --needed base-devel git curl unzip xz zip glu jdk17-openjdk android-tools
#   paru -S android-sdk-cmdline-tools-latest   # AUR; any AUR helper works
# Then run this, and `source env.sh` in each new terminal before `flutter run`.
# On GitHub (CI is set) Flutter and the SDK are already there.
set -eu
cd "$(dirname "$0")"

# Install Flutter and the Android SDK inside this folder.
if [ -z "${CI:-}" ]; then
    source ./env.sh

    [ -x flutter/bin/flutter ] ||
        git clone -b stable https://github.com/flutter/flutter.git flutter

    if [ ! -x "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" ]; then
        sdkmanager=$(command -v sdkmanager || echo /opt/android-sdk/cmdline-tools/latest/bin/sdkmanager)
        "$sdkmanager" --sdk_root="$ANDROID_HOME" 'cmdline-tools;latest' platform-tools
    fi
    flutter doctor --android-licenses
fi

# Create the Android project files, which are not kept in Git.
# Do not keep the sample test that flutter create adds: it does not fit this app.
[ -e test ] && had_test=1 || had_test=
flutter create --platforms=android --org io.github.jrepan --project-name kalender .
[ -n "$had_test" ] || rm -rf test
manifest=android/app/src/main/AndroidManifest.xml
sed -i 's|android:label="[^"]*"|android:label="Kalender"|' "$manifest"
# The app needs the network.
grep -q 'android.permission.INTERNET' "$manifest" ||
    sed -i 's|^\( *\)<application|\1<uses-permission android:name="android.permission.INTERNET"/>\n\1<application|' "$manifest"
# Backups of encrypted storage cannot be restored, so turn them off.
grep -q 'android:allowBackup' "$manifest" ||
    sed -i 's|<application|<application android:allowBackup="false"|' "$manifest"

flutter pub get
[ -n "${CI:-}" ] || flutter doctor
