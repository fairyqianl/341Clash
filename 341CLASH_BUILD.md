# 341Clash maintenance notes

## Source baseline

- Upstream: `https://github.com/chen08209/FlClash`
- Stable tag: `v0.9.5`
- Baseline commit: `deba70d80d2af509171f9c6465de9d14719f0399`
- License: GPL-3.0; the upstream copyright and license files are retained.

The Android application id is `com.sqlpxc.clash341`. The display name is
`341Clash`. The original icon, VPN service, proxy core, permissions and
application logic are retained. The package id and app data paths are changed
so the personal build can be installed beside the upstream app.

## Cloud build

`.github/workflows/build-android-arm64.yml` is a manual-only workflow derived
from the upstream build workflow. It uses GitHub-hosted Ubuntu, Flutter 3.50.1,
Go 1.27.1 and Android NDK r28c, checks out submodules, and produces only the
`arm64-v8a` APK as the `341Clash-android-arm64` artifact.

Required repository secrets:

- `KEYSTORE_B64`: base64 of the private `.jks` file
- `KEY_ALIAS`
- `STORE_PASSWORD`
- `KEY_PASSWORD`

Keep the original `.jks` file, alias and both passwords in an offline encrypted
backup. Losing them means future APKs cannot replace the installed signed app.
Never commit `android/app/keystore.jks` or `android/local.properties`.

The in-app update repository is configured as `fairyqianl/341Clash`. This
prevents the personal build from downloading the upstream FlClash APK.

## First verification

After the first successful artifact download, install it beside upstream
FlClash and verify: launch, VPN start/stop, subscription import/update, profile
storage, background running, and that the About/update page points to the
personal repository. Real-device verification is intentionally not claimed by
the source build alone.
