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
assert.match(read('lib/providers/actions/setup.dart'), /DynamicLibrary\.open\('libconcord\.so'\)/);
assert.ok(imports.includes('concord_open_callback') && imports.includes('concord_start'));
for (const symbol of new Set(imports)) assert.ok(exports.includes('fn ' + symbol + '('), symbol);
const session = read('services/host/src/desktop/session.rs');
assert.match(session, /use concord_ipc::\{respond,/);
assert.ok(session.includes('respond(&mut stream, token).await?'));
const label = core('crates/ipc/src/auth.rs').match(/const LABEL: &\[u8\] = b"([^"]+)"/)[1];
assert.equal(label, 'concord-ipc/1');
for (const symbol of ['host_open', 'host_send', 'host_close']) {
  assert.ok(read(jni + 'host.rs').includes('find(c"' + symbol + '")'));
  assert.ok(read('plugins/bridge/rust/src/service.rs').includes('fn ' + symbol + '('));
}
const defaults = readFileSync('android/common/src/main/java/com/sqlpxc/clash341/common/NikkiDefaults.kt', 'utf8');
const patch = readFileSync('tool/nikki/windows-tun.patch', 'utf8');
execFileSync('git', ['apply', '--check', '--ignore-space-change', '-'], {
  cwd: join(app, 'concord'), input: patch,
});
const service = 'android/service/src/main/java/com/follow/clash/service/';
assert.ok(read(service + 'VpnService.kt').includes('options.tunnel.install('));
const vpn = read('services/host/src/recipe/vpn.rs');
assert.ok(vpn.includes('"198.18.0.1/30"') && vpn.includes('"fdfe:dcba:9876::1/126"'));
assert.ok(vpn.includes('server_beside(text, bits)'));
const tun = 'concord/crates/engine/src/tun.rs';
let probe = readFileSync(new URL('nikki_probe.rs', import.meta.url), 'utf8');
for (const key of ['IPV4_ADDRESS', 'IPV6_ADDRESS', 'DNS', 'DNS6']) {
  const value = defaults.match(new RegExp('const val ' + key + ' = "([a-fA-F0-9.:/]+)"'))[1];
  if (key.endsWith('_ADDRESS')) assert.ok(patch.includes('"' + value + '"'), key);
  probe = probe.replaceAll('@' + key + '@', value);
}
assert.match(core('crates/tun/src/device/windows.rs'), /options\.resolver\(family\)\.filter\(\|_\| options\.auto_route\)/);
assert.match(core('crates/tun/src/options.rs'), /self\.addresses\(family\)\.first\(\)\.and_then\(next_host\)/);
assert.match(core('crates/engine/src/engine/tun.rs'), /options_of\(\s*&desired\.config,\s*desired\.inet4,\s*desired\.ipv6,\s*&self\.env\.host\.resources,\s*\)/);
assert.ok(!read(tun).includes('mod nikki_probe'));
const testing = 'concord/crates/tun/src/testing.rs';
assert.ok(read(testing).includes('use crate::route::{IfaceInfo, Os};'));
appendFileSync(join(app, testing), `
pub mod nikki {
    pub use crate::route::{IfaceInfo, Os, Step, plan_desktop};
}
`);
const compose = 'concord/crates/compose/src/tests.rs';
assert.ok(read(compose).includes('fn a_recipe_makes_its_document_in_order()'));
appendFileSync(join(app, compose), `
#[test]
fn nikki_provider_cache_paths() {
    let mut root = json!({
        "proxy-providers": {"remote": {"url":"https://example.com/proxy.yaml"}},
        "rule-providers": {"remote": {"url":"https://example.com/rule.yaml"}}
    });
    confine_providers(root.as_object_mut().unwrap(), "providers/7");
    for (section, kind, file) in [
        ("proxy-providers", "proxies", "proxy.yaml"),
        ("rule-providers", "rules", "rule.yaml"),
    ] {
        let key = format!("remote@https://example.com/{file}");
        let hash = hex::encode(Md5::digest(key.as_bytes()));
        assert_eq!(root[section]["remote"]["path"], format!("providers/7/{kind}/{hash}"));
    }
}
`);
const namespace = defaults.match(/^package (\S+)\.common/m)[1];
assert.equal(className, 'com.follow.clash.core.mobile.Mobile');
writeFileSync(join(app, jni, 'glue.rs'), glue.replaceAll('com.follow.clash', namespace));
appendFileSync(join(app, tun), '\n#[cfg(test)]\nmod nikki_probe {\n' + probe + '\n}\n');
console.log('Verified', methods.length, 'JNI names,', new Set(imports).size, 'C symbols and IPC label', label);
