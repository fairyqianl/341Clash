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
  requireText('lib/nikki/upgrades.dart', '6: _migratePrimary', '7: nikkiInstallDefaults', 'UpdateChannel.pre');

  const constants = load('lib/common/constant.dart');
  const version = /helperProtocolVersion\s*=\s*Platform\.isWindows\s*\?\s*'(\d+)'/.exec(constants)?.[1];
  const protocol = load('services/helper/src/service/protocol.rs');
  assert.ok(version, 'Missing Windows Helper version');
  assert.equal(/#\[cfg\(windows\)\]\s+pub\(super\) const PROTOCOL_VERSION: &str = "(\d+)"/
    .exec(protocol)?.[1], version, 'Windows Helper protocol mismatch');
  const jni = load('android/core/jni/src/glue.rs');
  for (const method of ['open_session', 'send_frame', 'close_session', 'set_platform_host', 'adopt_fd']) {
    assert.ok(jni.includes('#[jni_mangle("com.sqlpxc.clash341.core.mobile.Mobile")]\npub fn ' + method),
      'JNI namespace drift: ' + method);
  }
  requireText('lib/core/api/channels/ffi_channel.dart',
    ...['init_dart_api', 'open', 'send', 'close'].map(name => "'concord_" + name + "'"));
  const installer = requireText('windows/packaging/exe/inno_setup.iss',
    'Lowercase(Value) = Lowercase(Expected)', '$_.Path.Equals(');
  for (const [key, kind] of [['CurrentVersion\\Run', 'False'], ['shell\\open\\command', 'True']]) {
    const checks = installer.split('\n').filter(line =>
      line.includes('RegQueryStringValue(') && line.includes(key));
    assert.equal(checks.length, 2, key);
    for (const line of checks) assert.ok(line.includes('and OwnsRegistration(Value, ' + kind + ') then'), key);
  }
  requireText('android/service/src/main/java/com/sqlpxc/clash341/service/models/TunAddresses.kt',
    'Endpoint(inet4Address, NikkiDefaults.IPV4_ADDRESS, NikkiDefaults.DNS, false)',
    'Endpoint(inet6Address, NikkiDefaults.IPV6_ADDRESS, NikkiDefaults.DNS6, true)');
  const addresses = ['192.168.174.101/30', 'fd7a:3c91:e4b2::101/126'];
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
    ['lib/core/api/channels/ffi_channel.dart', "'concord_open'", "'other_open'", /concord_open/],
    ['services/helper/src/service/protocol.rs', 'PROTOCOL_VERSION:', 'OTHER_VERSION:', /protocol mismatch/],
    ['windows/packaging/exe/inno_setup.iss', 'OwnsRegistration(Value, True)',
      'PointsIntoApp(Value)', /command/],
    ['android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt',
      '192.168.174.102', '198.18.0.2', /192\.168\.174\.102/],
  ]) {
    assert.throws(() => validate(path => path === file ? read(path).replace(from, to) : read(path)), problem);
  }
});
