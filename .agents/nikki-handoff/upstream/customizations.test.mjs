import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { brandAssets } from './mapping.mjs';

const root = new URL('../../../', import.meta.url);
const read = path => readFileSync(new URL(path, root), 'utf8').replaceAll('\r', '');

function validate(load) {
  function requireText(file, ...expected) {
    const text = load(file);
    for (const value of expected) assert.ok(text.includes(value), file + ' missing ' + value);
    return text;
  }
  const about = requireText('lib/views/about.dart', 'assets/images/icon.png', 'ClipOval(',
    'NikkiPalette.of(', 'UpdateChannel.values', 'checkUpdate(user: true)');
  assert.doesNotMatch(about, /telegram|t\.me\/|June2|Arue/i);
  requireText('lib/pages/home.dart', 'NikkiHomeShell(');
  requireText('lib/nikki/nikki_hero_medallion.dart',
    'NikkiAssets.heroIdle', 'NikkiAssets.heroRunning', 'NikkiAssets.heroError');
  requireText('lib/nikki/nikki_backdrop_canvas.dart', ...['Portrait', 'Landscape']
    .flatMap(mode => ['Light', 'Dark'].map(tone => 'NikkiAssets.backdrop' + mode + tone)));
  const host = 'services/host/src/';
  requireText(host + 'settings/upgrades.rs', 'nikki_primary,', 'nikki_install_defaults,',
    'nikki_keep_colors,', '0xFFE1_6A98', '["updateChannel"] = json!("pre")');
  requireText(host + 'engine/app_update/release.rs', '"fairyqianl/341Clash"', 'NikkiClash-{}-SHA256SUMS');
  requireText('lib/providers/actions/update.dart', 'system.isAndroid || system.isWindows', 'await _openInBrowser(uri)');
  requireText('services/door/src/resident/windows.rs', 'com.sqlpxc\\NikkiClash');
  assert.match(load('services/cli/src/host.rs'), /if cfg!\(windows\) \{\s*"NikkiClash"/);
  requireText(host + 'engine/tray/mod.rs', 'const NAME: &str = "NikkiClash";');
  requireText(host + 'backup/web_dav.rs', 'const DIRECTORY: &str = "NikkiClash";');
  requireText(host + 'backup/names.rs', 'const START: &str = "NikkiClash_backup_";');
  const setup = requireText('windows/packaging/exe/inno_setup.iss', '$files -contains $_.Path');
  assert.doesNotMatch(setup, /AddCliToPath|RegWriteExpandStringValue\(HKLM, ENVIRONMENT/);
  requireText('services/helper/names.txt', 'HELPER_PROTOCOL_WINDOWS=10', 'HELPER_CORE_PIPE=\\\\.\\pipe\\NikkiClashCore_');
  for (const path of ['services/helper/src/service/protocol.rs', host + 'desktop/helper.rs']) {
    assert.ok(load(path).includes('env!("HELPER_PROTOCOL_WINDOWS")'), 'Windows Helper protocol mismatch');
  }
  const jni = load('android/core/jni/src/glue.rs');
  for (const method of ['open_session', 'send_frame', 'close_session', 'open_host', 'send_to_host', 'close_host', 'set_platform_host', 'adopt_fd']) {
    assert.ok(jni.includes('#[jni_mangle("com.sqlpxc.clash341.core.mobile.Mobile")]\npub fn ' + method),
      'JNI namespace drift: ' + method);
  }
  requireText('lib/core/api/channels/ffi_channel.dart',
    ...['open_callback', 'send', 'close'].map(name => "'concord_" + name + "'"));
  const installer = requireText('windows/packaging/exe/inno_setup.iss',
    'Lowercase(Value) = Lowercase(Expected)', '$files -contains $_.Path');
  for (const [key, kind] of [['CurrentVersion\\Run', 'False'], ['shell\\open\\command', 'True']]) {
    const checks = installer.split('\n').filter(line =>
      line.includes('RegQueryStringValue(') && line.includes(key));
    assert.equal(checks.length, 2, key);
    for (const line of checks) assert.ok(line.includes('and OwnsRegistration(Value, ' + kind + ') then'), key);
  }
  requireText('android/service/src/main/java/com/sqlpxc/clash341/service/VpnService.kt',
    'options.tunnel.install(', 'address = tunnel.addresses', 'dns = tunnel.hijackedDns');
  const addresses = ['192.168.174.101/30', 'fd7a:3c91:e4b2::101/126'];
  requireText(host + 'recipe/vpn.rs', ...addresses, 'os == "android"', '(!android && text == default)');
  requireText(host + 'tests/vpn.rs', '192.168.174.102/32', 'fd7a:3c91:e4b2::102/128');
  requireText('tool/nikki/windows-tun.patch', ...addresses.map(ip => 'Prefix::parse("' + ip + '")'));
  requireText('android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt',
    ...addresses, 'DNS = "192.168.174.102"', 'DNS6 = "fd7a:3c91:e4b2::102"');
}

test('the packaged artwork matches the reviewed Git objects', () => {
  const files = Object.keys(brandAssets);
  assert.ok(files.length > 0);
  const hashes = execFileSync('git', ['hash-object', '--', ...files], { cwd: root, encoding: 'utf8' });
  assert.deepEqual(hashes.trim().split(/\r?\n/), Object.values(brandAssets));
});

test('the theme, upgrade hooks, core bridges and VPN settings agree', () => validate(read));

test('rejects missing mounts, restored links and silent native or DNS regressions', () => {
  for (const [file, from, to, problem] of [
    ['lib/pages/home.dart', 'NikkiHomeShell(', 'SizedBox(', /NikkiHomeShell/],
    ['lib/views/about.dart', 'assets/images/icon.png', 'assets/images/icon.png telegram', /telegram/],
    ['android/core/jni/src/glue.rs', 'jni_mangle("com.sqlpxc.clash341', 'jni_mangle("com.follow.clash', /JNI/],
    ['lib/core/api/channels/ffi_channel.dart', "'concord_open_callback'", "'other_open'", /concord_open/],
    ['services/helper/src/service/protocol.rs', 'HELPER_PROTOCOL_WINDOWS', 'OTHER_VERSION', /protocol mismatch/],
    ['windows/packaging/exe/inno_setup.iss', 'OwnsRegistration(Value, True)',
      'PointsIntoApp(Value)', /command/],
    ['android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt',
      '192.168.174.102', '198.18.0.2', /192\.168\.174\.102/],
  ]) {
    assert.throws(() => validate(path => path === file ? read(path).replace(from, to) : read(path)), problem);
  }
});

test('system plugin imports resolve to the host common package', () => {
  const directory = 'plugins/system/android/src';
  const paths = execFileSync('git', ['ls-files', '--', directory], { cwd: root, encoding: 'utf8' });
  for (const path of paths.split(/\r?\n/).filter(path => path.endsWith('.kt'))) {
    assert.doesNotMatch(read(path), /^import com\.follow\.clash\.common\./m, path);
  }
});
