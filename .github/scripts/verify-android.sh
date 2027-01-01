set -euo pipefail
[[ "$UPGRADE_FROM" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.[1-9][0-9]*$ &&
   "$UPGRADE_VERSION_CODE" =~ ^[1-9][0-9]{0,9}$ && "$UPGRADE_APK_SHA256" =~ ^[a-f0-9]{64}$ &&
   "$TRIAL_BUILD" =~ ^(true|false)$ ]] || { echo '::error::Invalid upgrade baseline or trial flag'; exit 1; }
expected=c75ef307c7b09d0b9c61ae724cbcd788c2aa3d62a3707741284a0064df56a3eb
if [[ "${1:-}" == "--check-keystore" ]]; then
  digest=$(keytool -exportcert -keystore android/app/keystore.jks -storepass:env STORE_PASSWORD -alias "$KEY_ALIAS" | sha256sum)
  if [[ "${digest%% *}" != "$expected" ]]; then
    echo "::error::The configured signing certificate differs from v$UPGRADE_FROM"
    exit 1
  fi
  echo "::notice::Configured signing certificate matches v$UPGRADE_FROM"
  exit 0
fi

apk="dist/NikkiClash-$VERSION_NO_V-android-arm64.apk"
tools=$(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d | sort -V | tail -1)
verify_signer() {
  local certs="$RUNNER_TEMP/signer.txt" digest
  "$tools/apksigner" verify --print-certs --print-certs-pem "$1" > "$certs"
  if [[ "$(grep -c 'BEGIN CERTIFICATE' "$certs")" != 1 ]]; then
    echo "::error::Expected one verified signing certificate for $(basename "$1")"
    exit 1
  fi
  digest=$(openssl x509 -in "$certs" -outform DER | sha256sum)
  if [[ "${digest%% *}" != "$expected" ]]; then
    echo "::error::Unexpected signer for $(basename "$1") with certificate SHA-256 ${digest%% *}"
    exit 1
  fi
}
"$tools/aapt" dump badging "$apk" > "$RUNNER_TEMP/badging.txt"
package=$(grep '^package:' "$RUNNER_TEMP/badging.txt")
code=$(sed -nE "s/.*versionCode='([0-9]+)'.*/\1/p" <<< "$package")
if [[ "$package" != "package: name='com.sqlpxc.nikkiclash' "* ||
      "$package" != *"versionName='$BASE_VERSION'"* ||
      ! "$code" =~ ^[0-9]+$ ]] || ((code <= UPGRADE_VERSION_CODE || code > 2100000000)); then
  echo "::error::Unexpected Android package metadata $package"
  exit 1
fi
if [[ "$TRIAL_BUILD" == true ]]; then
  old="$RUNNER_TEMP/baseline.apk"
  curl -fsSL --retry 3 -o "$old" "$GITHUB_SERVER_URL/$GITHUB_REPOSITORY/releases/download/v$UPGRADE_FROM/NikkiClash-$UPGRADE_FROM-android-arm64.apk"
  echo "$UPGRADE_APK_SHA256  $old" | sha256sum -c -
  verify_signer "$old"
  "$tools/aapt" dump badging "$old" > "$RUNNER_TEMP/baseline-badging.txt"
  grep -F "package: name='com.sqlpxc.nikkiclash' versionCode='$UPGRADE_VERSION_CODE' versionName='${UPGRADE_FROM%.*}'" "$RUNNER_TEMP/baseline-badging.txt"
fi
verify_signer "$apk"
echo "::notice::Verified NikkiClash v$UPGRADE_FROM signer, versionName=$BASE_VERSION versionCode=$code"
for file in libcore_jni.so libbridge.so libconcord.so; do
  unzip -t "$apk" "lib/arm64-v8a/$file"
done
if unzip -Z1 "$apk" | grep -Fx "lib/arm64-v8a/libconcord_tsnet.so"; then
  echo "::error::Unexpected old tsnet library"
  exit 1
fi
unzip -p "$apk" lib/arm64-v8a/libcore_jni.so > "$RUNNER_TEMP/jni.so"
unzip -p "$apk" lib/arm64-v8a/libconcord.so > "$RUNNER_TEMP/concord.so"
unzip -p "$apk" lib/arm64-v8a/libbridge.so > "$RUNNER_TEMP/bridge.so"
readelf -Ws "$RUNNER_TEMP/bridge.so" > "$RUNNER_TEMP/bridge.symbols"
readelf -Ws "$RUNNER_TEMP/jni.so" > "$RUNNER_TEMP/jni.symbols"
readelf -Ws "$RUNNER_TEMP/concord.so" > "$RUNNER_TEMP/concord.symbols"
for method in openSession sendFrame closeSession openHost sendToHost closeHost setPlatformHost adoptFd; do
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
for symbol in host_open host_send host_close; do
  grep -E "[[:space:]]${symbol}$" "$RUNNER_TEMP/bridge.symbols" || exit 1
done
for value in 192.168.174.101/30 fd7a:3c91:e4b2::101/126; do
  grep -aFq "$value" "$RUNNER_TEMP/bridge.so" || {
    echo "::error::Missing Android VPN parameter $value"
    exit 1
  }
done
