#!/usr/bin/env bash
# Build a signed release APK for this game without Gradle.
#
# Usage:
#   ./android/build.sh
#
# Environment overrides:
#   VERSION_NAME (default 1.0.0), VERSION_CODE (default 1)
#   ANDROID_HOME, BUILD_TOOLS, PLATFORM_JAR, JAVA_HOME
#   KEYSTORE, KEY_ALIAS, KEYSTORE_PASSWORD, KEY_PASSWORD
#
# Without KEYSTORE set, the build is signed with the standard Android debug
# key (~/.android/debug.keystore), which is fine for personal sideloading.
set -euo pipefail

SLUG="sky-dash"

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GAME_DIR="$(cd "$HERE/.." && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Android/Sdk}}"
BUILD_TOOLS="${BUILD_TOOLS:-$SDK/build-tools/35.0.0}"
PLATFORM_JAR="${PLATFORM_JAR:-$SDK/platforms/android-35/android.jar}"
JAVA_HOME="${JAVA_HOME:-$HOME/Android/jdk/21}"
JAVAC="$JAVA_HOME/bin/javac"
PYTHON="${PYTHON:-python3}"

VERSION_NAME="${VERSION_NAME:-1.0.0}"
VERSION_CODE="${VERSION_CODE:-1}"

KEYSTORE="${KEYSTORE:-$HOME/.android/debug.keystore}"
KEY_ALIAS="${KEY_ALIAS:-androiddebugkey}"
KEYSTORE_PASSWORD="${KEYSTORE_PASSWORD:-android}"
KEY_PASSWORD="${KEY_PASSWORD:-$KEYSTORE_PASSWORD}"

for tool in "$BUILD_TOOLS/aapt2" "$BUILD_TOOLS/d8" "$BUILD_TOOLS/zipalign" "$BUILD_TOOLS/apksigner" "$JAVAC" "$PLATFORM_JAR"; do
  if [ ! -e "$tool" ]; then
    echo "error: missing required tool or file: $tool" >&2
    exit 1
  fi
done
if [ ! -f "$KEYSTORE" ]; then
  echo "error: keystore not found: $KEYSTORE" >&2
  exit 1
fi

OUT="$HERE/build"
rm -rf "$OUT"
mkdir -p "$OUT/assets/www" "$OUT/classes" "$OUT/dex" "$OUT/res-compiled"

# Stage the game files (everything at the repo root except repo/tooling metadata).
(
  cd "$GAME_DIR"
  find . -mindepth 1 -maxdepth 1 \
    ! -name android ! -name .git ! -name .gitignore ! -name README.md ! -name LICENSE \
    ! -name '*.apk' ! -name '*.aab' -exec cp -R {} "$OUT/assets/www/" \;
)

"$BUILD_TOOLS/aapt2" compile --dir "$HERE/res" -o "$OUT/res-compiled/res.zip"

"$BUILD_TOOLS/aapt2" link \
  -o "$OUT/base-unaligned.apk" \
  -I "$PLATFORM_JAR" \
  --manifest "$HERE/AndroidManifest.xml" \
  -A "$OUT/assets" \
  --min-sdk-version 24 \
  --target-sdk-version 35 \
  --version-code "$VERSION_CODE" \
  --version-name "$VERSION_NAME" \
  --auto-add-overlay \
  "$OUT/res-compiled/res.zip"

"$JAVAC" --release 11 -Xlint:-options -cp "$PLATFORM_JAR" -d "$OUT/classes" "$HERE/src/MainActivity.java"

# shellcheck disable=SC2046
"$BUILD_TOOLS/d8" --release --lib "$PLATFORM_JAR" --min-api 24 --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class' | sort)

"$PYTHON" - "$OUT/base-unaligned.apk" "$OUT/dex/classes.dex" <<'PY'
import os
import sys
import zipfile

apk, dex = sys.argv[1], sys.argv[2]
tmp = apk + ".tmp"
with zipfile.ZipFile(apk, "r") as zin, zipfile.ZipFile(tmp, "w") as zout:
    for info in zin.infolist():
        data = zin.read(info.filename)
        if info.filename == "resources.arsc":
            # Required for targetSdk >= 30: stored uncompressed and 4-byte aligned.
            info.compress_type = zipfile.ZIP_STORED
        zout.writestr(info, data)
    zout.write(dex, "classes.dex", compress_type=zipfile.ZIP_DEFLATED)
os.replace(tmp, apk)
PY

"$BUILD_TOOLS/zipalign" -f -p 4 "$OUT/base-unaligned.apk" "$OUT/aligned.apk"

APK_OUT="$OUT/${SLUG}-v${VERSION_NAME}.apk"
"$BUILD_TOOLS/apksigner" sign \
  --ks "$KEYSTORE" \
  --ks-key-alias "$KEY_ALIAS" \
  --ks-pass "pass:$KEYSTORE_PASSWORD" \
  --key-pass "pass:$KEY_PASSWORD" \
  --out "$APK_OUT" \
  "$OUT/aligned.apk"

"$BUILD_TOOLS/apksigner" verify "$APK_OUT"
echo "APK: $APK_OUT ($(du -h "$APK_OUT" | cut -f1))"
