set -euo pipefail
apk="dist/NikkiClash-$VERSION_NO_V-android-arm64.apk"
tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
"$tools/apksigner" verify --print-certs "$apk" > "$RUNNER_TEMP/signer.txt"
signer=$(sed -n 's/^Signer #1 certificate SHA-256 digest: //p' "$RUNNER_TEMP/signer.txt")
expected=c75ef307c7b09d0b9c61ae724cbcd788c2aa3d62a3707741284a0064df56a3eb
if [[ "$signer" != "$expected" ]]; then
  echo "::error::APK signer differs from v0.9.5.5"
  exit 1
fi
"$tools/aapt" dump badging "$apk" > "$RUNNER_TEMP/badging.txt"
package=$(grep '^package:' "$RUNNER_TEMP/badging.txt")
code=$(sed -nE "s/.*versionCode='([0-9]+)'.*/\1/p" <<< "$package")
if [[ "$package" != "package: name='com.sqlpxc.nikkiclash' "* ||
      "$package" != *"versionName='$BASE_VERSION'"* ||
      ! "$code" =~ ^[0-9]+$ ]] || ((code <= 2026112401 || code > 2100000000)); then
  echo "::error::Unexpected Android package metadata $package"
  exit 1
fi
if [[ "$GITHUB_REF" == refs/heads/codex/nikki-concord-096 ]]; then
  old="$RUNNER_TEMP/baseline.apk"
  curl -fsSL --retry 3 -o "$old" "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/releases/download/v0.9.5.5/NikkiClash-0.9.5.5-android-arm64.apk"
  echo "21d6585e58455ecc9c3efb1a8bd5e31058f12da819d9be3691802a2aa6d8d26c  $old" | sha256sum -c -
  "$tools/apksigner" verify --print-certs "$old" | grep -Fx "Signer #1 certificate SHA-256 digest: $signer"
  "$tools/aapt" dump badging "$old" | grep -F "package: name='com.sqlpxc.nikkiclash' versionCode='2026112401' versionName='0.9.5'"
fi
echo "::notice::Verified NikkiClash v0.9.5.5 signer, versionName=$BASE_VERSION versionCode=$code"
for file in libcore_jni.so libconcord.so libconcord_tsnet.so; do
  unzip -t "$apk" "lib/arm64-v8a/$file"
done
unzip -p "$apk" lib/arm64-v8a/libcore_jni.so > "$RUNNER_TEMP/jni.so"
unzip -p "$apk" lib/arm64-v8a/libconcord.so > "$RUNNER_TEMP/concord.so"
unzip -p "$apk" 'classes*.dex' > "$RUNNER_TEMP/classes.dex"
readelf -Ws "$RUNNER_TEMP/jni.so" > "$RUNNER_TEMP/jni.symbols"
readelf -Ws "$RUNNER_TEMP/concord.so" > "$RUNNER_TEMP/concord.symbols"
for method in openSession sendFrame closeSession setPlatformHost adoptFd; do
  grep -E "[[:space:]]Java_com_sqlpxc_clash341_core_mobile_Mobile_${method}$" "$RUNNER_TEMP/jni.symbols" || {
    echo "::error::Missing Android JNI export $method"
    exit 1
  }
done
for symbol in start set_platform_host open_callback send close adopt_fd init_dart_api open; do
  grep -E "[[:space:]]concord_${symbol}$" "$RUNNER_TEMP/concord.symbols" || {
    echo "::error::Missing Android core export $symbol"
    exit 1
  }
done
for value in 192.168.174.101/30 fd7a:3c91:e4b2::101/126 192.168.174.102 fd7a:3c91:e4b2::102; do
  grep -aFq "$value" "$RUNNER_TEMP/classes.dex" || {
    echo "::error::Missing Android VPN parameter $value"
    exit 1
  }
done
