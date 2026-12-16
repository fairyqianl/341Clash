import assert from 'node:assert/strict';
import { appendFileSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const upstream = process.argv[2];
const read = path => readFileSync(path, 'utf8');
const config = read('build_config.yaml');
const name = config.match(/^product_name: (\w+)$/m)[1];
const core = name + 'Core';
const service = name + 'HelperService';
const helper = join(upstream, 'services/helper');
const protocol = join(helper, 'src/service/protocol.rs');
const names = join(helper, 'names.txt');
const code = read(protocol);
const current = read('lib/common/constant.dart');
const incoming = read(join(upstream, 'lib/common/constant.dart'));
const version = source => source.match(/helperProtocolVersion = Platform\.isWindows \? '(\d+)'/)[1];
const target = version(incoming);
assert.match(code, /CORE_PIPE_PREFIX: &str = r"\\\\\.\\pipe\\FlClashCore_"/);
assert.ok(code.includes('PROTOCOL_VERSION: &str = "' + target + '"'));
assert.notEqual(core, 'FlClashCore');
assert.notEqual(service, 'FlClashHelperService');

const test = String.raw`
#[cfg(test)]
#[test]
fn nikki_windows_identity() {
    let id = "0123456789abcdef0123456789abcdef";
    assert_eq!(PROTOCOL_VERSION, "${target}");
    assert_eq!(env!("CORE_NAME"), "@CORE@.exe");
    assert_eq!(env!("HELPER_SERVICE_NAME"), "@SERVICE@");
    assert_eq!(env!("HELPER_PORT_KEY"), r"SYSTEM\CurrentControlSet\Services\@SERVICE@\Runtime");
    assert!(is_allowed_core_address(&format!(r"\\.\pipe\@CORE@_{id}")));
    assert!(!is_allowed_core_address(&format!(r"\\.\pipe\FlClashCore_{id}")));
    assert!(!is_allowed_core_address(&format!(r"\\.\pipe\341ClashCore_{id}")));
}
`.replaceAll('@CORE@', core).replaceAll('@SERVICE@', service);
writeFileSync(names, read(names).replaceAll('FlClashHelperService', service));
writeFileSync(protocol, code.replaceAll('FlClashCore', core) + test);
if (process.env.GITHUB_ENV) appendFileSync(process.env.GITHUB_ENV, 'CORE_NAME=' + core + '.exe\n');
console.log('Windows Helper protocol', version(current), '→', target);
