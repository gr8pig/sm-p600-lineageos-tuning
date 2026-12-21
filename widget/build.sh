#!/bin/bash
# Build, sign and install the Nyheter widget without Gradle (aapt2 + javac + d8 + apksigner).
#   ./build.sh                      -> uses ./sdk (see below), key in ./local.jks (created on first run, gitignored)
# Needs: JDK 17 (brew install openjdk@17), Android build-tools 35 + platforms/android-35 in ./sdk
#   sdk/build-tools/35.0.0/{aapt2,d8,zipalign,apksigner}  sdk/platforms/android-35/android.jar
# Rebuilding with a different key requires uninstalling the old APK (signature mismatch) and re-checking the
# helper's app-id in helper/nyheter.rc.
set -eu
cd "$(dirname "$0")"
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17}"
export PATH="$JAVA_HOME/bin:$PWD/sdk/build-tools/35.0.0:$PATH"
jar=$PWD/sdk/platforms/android-35/android.jar
ks=$PWD/local.jks; pass=$PWD/sign.pass
if [ ! -f "$ks" ]; then
  umask 077
  openssl rand -hex 24 > "$pass"
  keytool -genkeypair -keystore "$ks" -storepass:file "$pass" -alias nyheter -keyalg RSA -keysize 3072 -validity 10000 -dname CN=Nyheter
fi
mkdir -p gen classes dex
d=app/src/main
aapt2 compile --dir "$d/res" -o res.zip
sed "s/<manifest /<manifest package=\"dev.example.feederwidget\" /" "$d/AndroidManifest.xml" > AndroidManifest.xml
aapt2 link -I "$jar" --manifest AndroidManifest.xml --min-sdk-version 26 --target-sdk-version 35 --version-code 2 --version-name 1.1 --java gen -o raw.apk res.zip
javac --release 11 -cp "$jar" -d classes $(find gen "$d/java" -name '*.java')
d8 --lib "$jar" --min-api 26 --output dex $(find classes -name '*.class')
zip -qj raw.apk dex/*.dex
zipalign -f 4 raw.apk aligned.apk
apksigner sign --ks "$ks" --ks-pass file:"$pass" --out Nyheter.apk aligned.apk
apksigner verify Nyheter.apk
adb ${ADB_SERIAL:+-s "$ADB_SERIAL"} install --no-incremental --no-streaming -r Nyheter.apk
