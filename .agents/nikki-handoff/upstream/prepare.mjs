import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { appendFileSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const app = process.argv[2];
const read = path => readFileSync(join(app, path), 'utf8');
const core = path => read('concord/' + path);
const jni = 'android/core/jni/src/';
const mobile = read('android/core/src/main/java/com/follow/clash/core/mobile/Mobile.kt');
const glue = read(jni + 'glue.rs');
const bindings = [...glue.matchAll(/#\[jni_mangle\("([^"]+)"\)\]\s*pub fn (\w+)/g)];
const methods = [...mobile.matchAll(/external fun (\w+)/g)].map(m => m[1]);
assert.ok(methods.length > 0);
const className = mobile.match(/^package (\S+)/m)[1] + '.Mobile';
assert.deepEqual(bindings.map(([, name, method]) => {
  assert.equal(name, className);
  return method.replace(/_([a-z])/g, (_, letter) => letter.toUpperCase());
}).sort(), methods.sort());

const dart = read('lib/core/api/channels/ffi_channel.dart');
const imports = [...read(jni + 'concord.rs').matchAll(/\bfn (concord_\w+)\(/g),
  ...dart.matchAll(/'(concord_\w+)'/g)].map(m => m[1]);
const exports = core('crates/ffi/src/abi.rs') + core('bins/android/src/abi.rs');
assert.match(dart, /DynamicLibrary\.open\('libconcord\.so'\)/);
assert.ok(imports.includes('concord_open') && imports.includes('concord_start'));
for (const symbol of new Set(imports)) assert.ok(exports.includes('fn ' + symbol + '('), symbol);
const label = read('lib/core/desktop/ipc_auth.dart').match(/const _label = '([^']+)'/)[1];
assert.ok(core('crates/ipc/src/auth.rs').includes('b"' + label + '"'));

const defaults = readFileSync('android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt', 'utf8');
const patch = readFileSync('tool/nikki/windows-tun.patch', 'utf8');
execFileSync('git', ['apply', '--check', '--ignore-space-change', '-'], {
  cwd: join(app, 'concord'), input: patch,
});
const vpn = read('android/service/src/main/java/com/follow/clash/service/VpnService.kt');
const tun = 'concord/crates/engine/src/tun.rs';
let probe = readFileSync(new URL('nikki_probe.rs', import.meta.url), 'utf8');
for (const key of ['IPV4_ADDRESS', 'IPV6_ADDRESS', 'DNS', 'DNS6']) {
  const value = defaults.match(new RegExp('const val ' + key + ' = "([a-fA-F0-9.:/]+)"'))[1];
  if (key.endsWith('_ADDRESS')) assert.ok(patch.includes('"' + value + '"'), key);
  assert.ok(vpn.includes('add(' + key + ')'), key);
  probe = probe.replaceAll('@' + key + '@', value);
}
assert.match(core('crates/tun/src/device/windows.rs'), /first\.next_host\(\)\.filter\(\|_\| options\.auto_route\)/);
assert.match(core('crates/engine/src/engine/tun.rs'), /options_of\(&applied\.tun, applied\.tun_inet4, ipv6\)/);
assert.ok(!read(tun).includes('mod nikki_probe'));
const namespace = defaults.match(/^package (\S+)\.common/m)[1];
assert.equal(className, 'com.follow.clash.core.mobile.Mobile');
writeFileSync(join(app, jni, 'glue.rs'), glue.replaceAll('com.follow.clash', namespace));
appendFileSync(join(app, tun), '\n#[cfg(test)]\nmod nikki_probe {\n' + probe + '\n}\n');
console.log('Verified', methods.length, 'JNI names,', new Set(imports).size, 'C symbols and IPC label', label);
