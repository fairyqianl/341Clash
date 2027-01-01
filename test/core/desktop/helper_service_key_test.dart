import 'dart:io';

import 'package:fl_clash/common/nikki_identity.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

const appHelperService = NikkiIdentity.helper;
const helperServiceKey = 'SYSTEM\\CurrentControlSet\\Services\\$appHelperService';
const helperUnitName = 'flclash-helper.service';
const helperUnitPath = '/etc/systemd/system/$helperUnitName';

YamlMap _yaml(String path) =>
    loadYaml(File(path).readAsStringSync()) as YamlMap;

void main() {
  test('the app looks for the names the Helper is built with', () {
    final names = {
      for (final line in File('services/helper/names.txt').readAsLinesSync())
        line.split('=').first: line.substring(line.indexOf('=') + 1),
    };

    expect(names, {
      'HELPER_SERVICE_NAME': appHelperService,
      'HELPER_PORT_KEY': '$helperServiceKey\\Runtime',
      'HELPER_PORT_VALUE': 'Port',
      'HELPER_UNIT_PATH': helperUnitPath,
      'HELPER_SOCKET_PATH': '/run/flclash/helper.sock',
      'HELPER_PROTOCOL_HEADER': 'x-flclash-helper-protocol',
      'HELPER_PROTOCOL_WINDOWS': '10',
      'HELPER_PROTOCOL_LINUX': '7',
      'HELPER_CORE_PIPE': NikkiIdentity.pipePrefix,
      'HELPER_CORE_DIRECTORY': NikkiIdentity.name,
    });
    expect(
      helperServiceKey,
      'SYSTEM\\CurrentControlSet\\Services\\${names['HELPER_SERVICE_NAME']}',
    );
  });

  group('every delivery step reads the names the hook publishes', () {
    final hook = {
      for (final match
          in RegExp(r"^const (\w+) = '([^']*)';$", multiLine: true).allMatches(
            File(
              'plugins/setup/setup_hooks/lib/src/artifact_set.dart',
            ).readAsStringSync(),
          ))
        match[1]!: match[2]!,
    };
    final root = hook['artifactsDir']!;
    final current = hook['currentName']!;
    final manifest = hook['manifestName']!;

    test('the hook publishes the names the app starts', () {
      expect(hook['coreName'], coreFileName);
      expect(hook['helperName'], appHelperService);
      expect(manifest, 'manifest.json');
      expect(hook['windowsHostName'], 'host/NikkiClash.exe');
      expect(hook['cliName'], 'flc');
      expect(hook['cliDir'], 'bin');
    });

    test('the CMake installs read the set the hook publishes', () {
      for (final path in ['windows/CMakeLists.txt', 'linux/CMakeLists.txt']) {
        final cmake = File(path).readAsStringSync();
        expect(cmake, contains('plugins/setup/cmake/install_core.cmake'));
        expect(cmake, contains('install_core('));
      }
      for (final MapEntry(key: path, value: fragments) in {
        'plugins/setup/cmake/install_core.cmake': [
          '/$root/\${FLUTTER_TARGET_PLATFORM}',
          '/$current',
          '/$manifest',
          'get_filename_component(core_dir',
        ],
        'windows/packaging/exe/inno_setup.iss': [
          '-Name {{APP_NAME}},{{CORE_NAME}},{{HELPER_NAME}},flc -ErrorAction',
          "ExpandConstant('{app}\\\\{{HELPER_NAME}}.exe')",
        ],
      }.entries) {
        final script = File(path).readAsStringSync();
        for (final fragment in fragments) {
          expect(script, contains(fragment), reason: path);
        }
      }
    });

    test('Xcode stages the set the hook publishes and copies what it '
        'staged', () {
      final project = File(
        'macos/Runner.xcodeproj/project.pbxproj',
      ).readAsStringSync().replaceAll('\r\n', '\n');
      String phase(String name) => RegExp(
        '/\\* $name \\*/ = \\{\\n(.*?)\\n\\t\\t\\};',
        dotAll: true,
      ).firstMatch(project)![1]!;
      String field(String id, String key) => RegExp(
        '\\t$id /\\* [^*]* \\*/ = \\{[^\\n]*?$key = ([^;\\s]+)',
      ).firstMatch(project)![1]!;

      final copied = [
        for (final build in RegExp(
          r'([0-9A-F]{24}) /\*',
        ).allMatches(phase('Copy Core')))
          field(field(build[1]!, 'fileRef'), 'path'),
      ];
      final stage = phase('Stage Core');
      final outputs =
          RegExp(
            r'\boutputPaths = \((.*?)\);',
            dotAll: true,
          ).firstMatch(stage)?[1] ??
          '';
      final staged = [
        for (final output in RegExp(
          r'"\$\(BUILT_PRODUCTS_DIR\)/([^"]+)"',
        ).allMatches(outputs))
          output[1]!,
      ];

      expect(copied, [coreFileName]);
      expect(staged, unorderedEquals([...copied, hook['hostName'], hook['cliName']]));
      expect(
        stage,
        allOf(
          contains(
            r'artifacts=\"$SRCROOT/../'
            '$root/macos'
            r'\"',
          ),
          contains(
            r'\"$artifacts/'
            '$current'
            r'\"',
          ),
          contains(
            r'manifest=\"$set_dir/'
            '$manifest'
            r'\"',
          ),
        ),
      );
    });
  });

  test('uninstalling a Linux package removes the unit the app installs', () {
    for (final format in ['deb', 'rpm']) {
      final scripts =
          (_yaml(
                    'linux/packaging/$format/make_config.yaml',
                  )['postuninstall_scripts']
                  as YamlList)
              .join('\n');
      expect(
        scripts,
        contains('systemctl disable --now $helperUnitName '),
        reason: format,
      );
      expect(scripts, contains('rm -f $helperUnitPath\n'), reason: format);
    }
  });
}
