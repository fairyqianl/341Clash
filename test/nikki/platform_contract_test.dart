import 'dart:io';

import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:fl_clash/common/nikki_identity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

String _read(String path) => File(path).readAsStringSync();

YamlMap _yaml(String path) => loadYaml(_read(path)) as YamlMap;

void main() {
  test('keeps the installed identity and updater on the same fork', () {
    expect(appName, 'NikkiClash');
    expect(releaseFilePrefix, appName);
    expect(NikkiIdentity.lockFile, '$appName.lock');
    expect(defaultPrimaryColor, 0xFFE16A98);
    final origin = Platform.environment['GITHUB_REPOSITORY'];
    if (origin != null) {
      expect(repository.toLowerCase(), origin.toLowerCase());
    }
  });

  test('Android install ID stays distinct from the plugin namespace', () {
    const common = 'android/common/src/main/java/com/sqlpxc/clash341/common';
    final gradle = _read('android/app/build.gradle.kts');
    expect(packageName, 'com.sqlpxc.clash341');
    expect(gradle, contains('namespace = "$packageName"'));
    expect(gradle, contains('applicationId = "com.sqlpxc.nikkiclash"'));
    final components = _read('$common/Components.kt');
    expect(components, contains('PACKAGE_NAME = "$packageName"'));
    final defaults = _read('$common/NikkiDefaults.kt');
    expect(defaults, contains('APP_NAME = "$appName"'));
    const service = 'android/service/src/main/java/com/sqlpxc/clash341/service';
    final vpn = _read('$service/VpnService.kt');
    expect(vpn, contains('options.tunnel.install('));
    expect(vpn, contains('builder.addRoute(ip, prefix)'));
    final tun = _read('services/host/src/recipe/vpn.rs');
    expect(tun, contains('(!android && text == default)'));
    expect(tun, contains('routes.iter().any(leads_there)'));
    expect(tun, contains('routes.push(format!("{server}/{bits}"))'));
  });

  test('Windows packaging and native clients share a service and pipe', () {
    const appHelperService = NikkiIdentity.helper;
    final build = _yaml('build_config.yaml');
    expect(build['product_name'], appName);
    expect(coreFileName, NikkiIdentity.core);
    final artifacts = _read('plugins/setup/setup_hooks/lib/src/artifact_set.dart');
    expect(artifacts, contains("const coreName = '$coreFileName'"));
    expect(artifacts, contains("const helperName = '$appHelperService'"));
    final cmake = _read('windows/CMakeLists.txt');
    expect(cmake, contains('set(BINARY_NAME "$appName")'));
    final runner = _read('windows/runner/Runner.rc');
    expect(runner, contains('"CompanyName", "com.sqlpxc"'));
    expect(runner, contains('"ProductName", "$appName"'));
    final installer = _yaml('windows/packaging/exe/make_config.yaml');
    expect(installer['app_id'], '9E4A2D18-7B3F-4C6E-A195-3D8F6B2E40C7');
    expect(installer['app_name'], appName);
    expect(installer['executable_name'], '$appName.exe');
    const helper = 'services/helper/src/service';
    final names = _read('services/helper/names.txt');
    expect(names, contains('HELPER_SERVICE_NAME=$appHelperService'));
    expect(names, contains(r'HELPER_PORT_KEY=SYSTEM\CurrentControlSet\Services\NikkiClashHelperService\Runtime'));
    final prefix = NikkiIdentity.pipePrefix;
    final hub = _read('$helper/protocol.rs');
    expect(hub, contains('CORE_PIPE_PREFIX: &str = env!("HELPER_CORE_PIPE")'));
    expect(names, contains('HELPER_CORE_PIPE=$prefix'));
    const desktop = 'services/host/src/desktop';
    expect(_read('$desktop/system/windows.rs'), contains('env!("HELPER_CORE_PIPE")'));
    expect(_read('$desktop/session.rs'), contains('format!("{:032x}", rand::rng().random::<u128>())'));
    expect(_read('services/door/src/resident/windows.rs'), contains(r'com.sqlpxc\NikkiClash'));
  });

  test('every registered Nikki image is present and bundled', () {
    final assets = _yaml('pubspec.yaml')['flutter']['assets'] as YamlList;
    final registry = _read('lib/ui/nikki/nikki_assets.dart');
    final paths = RegExp(r"'(assets/images/nikki/[^']+)'").allMatches(registry);
    expect(paths, isNotEmpty);
    for (final match in paths) {
      final file = File(match[1]!);
      expect(file.existsSync(), isTrue, reason: file.path);
      final folder = file.parent.path.replaceAll('\\', '/');
      expect(assets, contains('$folder/'));
    }
  });

  test('the active workflow publishes one coordinated pre-release', () {
    final workflow = _yaml('.github/workflows/build-android-arm64.yml');
    final jobs = workflow['jobs'] as YamlMap;
    expect(
      jobs.keys,
      unorderedEquals(['meta', 'android-arm64', 'windows-amd64', 'publish']),
    );
    expect(workflow['on']['push']['branches'], contains('codex/nikki-clash'));
    expect(workflow['on']['push']['paths-ignore'], contains('.agents/**'));
    expect(workflow['concurrency']['cancel-in-progress'], isFalse);
    final publish = jobs['publish'] as YamlMap;
    expect(publish['needs'], containsAll(['android-arm64', 'windows-amd64']));
    final steps = (publish['steps'] as YamlList).cast<YamlMap>();
    final verify = steps.singleWhere(
      (step) => step['name'] == 'Verify manifests and assemble SHA256SUMS',
    );
    expect(verify['run'], contains('prepare-release.mjs'));
    final guard = steps.last['if'] as String;
    expect(guard, contains("github.ref == 'refs/heads/codex/nikki-clash'"));
    expect(guard, contains("needs.meta.outputs.should_publish == 'true'"));
    final script = steps.last['run'] as String;
    expect(script, contains('--prerelease'));
  });
}
