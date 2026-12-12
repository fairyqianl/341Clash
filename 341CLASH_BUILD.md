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

The NikkiClash variant is developed on branch `codex/nikki-clash` (see
[`.agents/nikki-handoff/README.md`](.agents/nikki-handoff/README.md) for the
full Android + Windows maintenance guide). On Android, its application id is
`com.sqlpxc.nikkiclash` and its display name is `NikkiClash`; the compiled
Kotlin namespace and Flutter/native channel namespace remain
`com.sqlpxc.clash341` so the service bridge is unchanged. On Windows, the
executable (`NikkiClash.exe`), Core (`NikkiClashCore.exe`), Helper service
(`NikkiClashHelperService`), named pipe, lock file, AppData path
(`com.sqlpxc\NikkiClash`), and Inno Setup `app_id` are isolated under
`NikkiClash` for side-by-side coexistence with upstream FlClash and 341Clash.
The variant keeps the same four Android signing secrets and the same proxy core.

## Cloud build

`.github/workflows/build-android-arm64.yml` (`Build NikkiClash (Android + Windows)`)
is derived from the upstream build workflow. On `codex/nikki-clash`, it ignores
pure documentation pushes (`**.md`, `.agents/**`), resolves `v<pubspec>.<N>`
aligned to the upstream 3-part base version, builds Android ARM64 (`ubuntu-latest`)
and Windows AMD64 installer + portable zip (`windows-latest`), merges a unified
`NikkiClash-<version>-SHA256SUMS`, and publishes a GitHub Pre-release. On `main`,
it builds without publishing NikkiClash Pre-releases. Manual `workflow_dispatch`
runs can override `source_tag`, toggle `publish_release`, or pick `platforms`
(`all` / `android` / `windows`).

For automatic pushes, the workflow defaults the recorded source tag to
`v0.9.5`; manual runs may override `source_tag`. This fallback was added after
Run #2 (`47074114808`) exposed that `workflow_dispatch` inputs are empty for a
push event. The fix is commit `1f42a209b4c4f82abb0424c1f6425b998e333c52`.

The first successful automatic build is Run #3:
`https://github.com/fairyqianl/341Clash/actions/runs/47074880851`.
Its `android-arm64` job succeeded and uploaded the non-expired artifact
`341Clash-android-arm64` (artifact id `15704009402`, approximately 56.6 MiB).
The NikkiClash workflow keeps the same build inputs and uploads
`NikkiClash-android-arm64` for the variant branch.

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
