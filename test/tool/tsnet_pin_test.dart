import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('Tailscale ships inside Concord without a separate Go library', () {
    final workspace = File('concord/Cargo.toml').readAsStringSync();
    expect(workspace, contains('"crates/tailscale"'));
    final hook = File('plugins/setup/setup_hooks/lib/src/build.dart')
        .readAsStringSync();
    expect(hook, contains('dist.manifest.core.sha256'));
    expect(hook, isNot(contains('tsnet')));
    final android = File('.github/scripts/verify-android.sh').readAsStringSync();
    expect(android, contains('Unexpected old tsnet library'));
  });

  test('the Helper still pins the exact desktop Core and rejects a rebuild', () {
    final check = File('.github/workflows/build-android-arm64.yml')
        .readAsStringSync();
    expect(check, contains('test ! -e concord_tsnet.dll'));
    expect(check, contains('sha256sum NikkiClashCore.exe'));
    expect(check, contains(')" NikkiClashHelperService.exe'));
    final hook = File('plugins/setup/setup_hooks/lib/src/service_builder.dart')
        .readAsStringSync();
    expect(hook, contains("'CORE_SHA256': coreSha256"));
    final hub = File('services/helper/src/service/hub.rs').readAsStringSync();
    expect(hub, contains('EXPECTED_CORE_SHA256'));
    expect(hub, contains('ping_params.core_sha256 != EXPECTED_CORE_SHA256'));
    expect(hub, contains('fn ping_rejects_a_core_sha256_that_does_not_match()'));
    expect(check, contains('services/helper/Cargo.toml --features windows-service'));
  });
}
