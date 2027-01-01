import 'dart:io';

import 'package:fl_clash/common/release_asset.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../tool/package.dart' as package;
import '../../tool/src/package/context.dart';
import '../../tool/src/package/manifest.dart';
import '../../tool/src/package/release_contract.dart';
import '../../tool/src/package/steps.dart';

const _version = '0.9.5';

String _read(String relative) =>
    File(p.join(Directory.current.path, relative)).readAsStringSync();

const _nikkiVersion = '0.9.5.4';

Future<void> _writeRelease(String directory) async {
  final entries = <ManifestEntry>[];
  for (final (os, arch) in const [
    (ReleaseOs.android, ReleaseArch.arm64),
    (ReleaseOs.windows, ReleaseArch.amd64),
  ]) {
    final context = PackageContext(
      root: Directory.current.path,
      os: os,
      arch: arch,
      version: _nikkiVersion,
      channel: 'stable',
      commit: 'c' * 40,
      installedVersion: '$_version+1',
      description: '',
      outputDirectory: directory,
    );
    for (final target in package.defaultTargets[os]!) {
      final plan = package.planTarget(
        context,
        target,
        androidArches: const [ReleaseArch.arm64],
      );
      for (final artifact in plan.artifacts) {
        File(
          context.outputPath(artifact.name),
        ).writeAsStringSync(artifact.name);
        entries.add(await describeArtifact(context, artifact));
      }
    }
  }
  writeManifest(directory, entries);
}

void main() {
  test('reads the names the site asks for from its script', () {
    expect(siteAssetNames(_read(siteScript), _version), [
      'FlClash-0.9.5-android-arm64.apk',
      'FlClash-0.9.5-android-armv7.apk',
      'FlClash-0.9.5-android-amd64.apk',
      'FlClash-0.9.5-windows-amd64-setup.exe',
      'FlClash-0.9.5-windows-arm64-setup.exe',
      'FlClash-0.9.5-windows-amd64-portable.zip',
      'FlClash-0.9.5-windows-arm64-portable.zip',
      'FlClash-0.9.5-macos-arm64.dmg',
      'FlClash-0.9.5-macos-amd64.dmg',
      'FlClash-0.9.5-linux-amd64.deb',
      'FlClash-0.9.5-linux-arm64.deb',
      'FlClash-0.9.5-linux-amd64.rpm',
      'FlClash-0.9.5-linux-arm64.rpm',
      'FlClash-0.9.5-linux-amd64.AppImage',
      'FlClash-0.9.5-linux-arm64.AppImage',
      'FlClash-0.9.5-SHA256SUMS',
    ]);
  });

  test('reads every link of the release notes template', () {
    final names = releaseNotesAssetNames(_read(releaseNotesTemplate), _version);

    expect(names, hasLength(17));
    expect(names.toSet(), hasLength(17));
    expect(
      names,
      containsAll([
        'FlClash-0.9.5-ios-arm64.ipa',
        'FlClash-0.9.5-ohos-arm64.hap',
        'FlClash-0.9.5-windows-arm64-setup.exe',
        'FlClash-0.9.5-windows-arm64-portable.zip',
        'FlClash-0.9.5-linux-arm64.AppImage',
        'FlClash-0.9.5-linux-arm64.deb',
        'FlClash-0.9.5-linux-arm64.rpm',
      ]),
    );
  });

  test('reads both disk images of the Homebrew cask', () {
    expect(homebrewAssetNames(_read(homebrewCaskTemplate), _version), [
      'FlClash-0.9.5-macos-arm64.dmg',
      'FlClash-0.9.5-macos-amd64.dmg',
    ]);
  });

  test('lists each installer the updater downloads', () {
    expect(
      updaterAssetNames(_version),
      unorderedEquals([
        'NikkiClash-0.9.5-android-arm64.apk',
        'NikkiClash-0.9.5-android-armv7.apk',
        'NikkiClash-0.9.5-android-amd64.apk',
        'NikkiClash-0.9.5-windows-amd64-setup.exe',
        'NikkiClash-0.9.5-windows-arm64-setup.exe',
        'NikkiClash-0.9.5-macos-arm64.dmg',
        'NikkiClash-0.9.5-macos-amd64.dmg',
      ]),
    );
  });

  test('refuses a source that still holds a placeholder', () {
    expect(
      () => siteAssetNames(
        _read(siteScript).replaceFirst('macos-arm64.dmg', r'macos-${arch}.dmg'),
        _version,
      ),
      throwsA(isA<PackageError>()),
    );
    expect(
      () => homebrewAssetNames(
        _read(homebrewCaskTemplate).replaceFirst('FlClash-', 'FlClash-LINE-'),
        _version,
      ),
      throwsA(isA<PackageError>()),
    );
  });

  group('NikkiClash Android arm64 and Windows amd64 release', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('release_contract'));
    tearDown(() => temp.deleteSync(recursive: true));

    test('serves every name it is looked up by', () async {
      await _writeRelease(temp.path);

      expect(releaseContractFailures(temp.path), []);
    });

    test('requires the portable ZIP alongside the two installers', () async {
      await _writeRelease(temp.path);
      const name = 'NikkiClash-0.9.5.4-windows-amd64-portable.zip';
      File(p.join(temp.path, name)).deleteSync();
      expect(releaseContractFailures(temp.path), [
        'portable download looks for $name, which is missing',
      ]);
    });

    test('names each reader of a missing file', () async {
      await _writeRelease(temp.path);
      File(
        p.join(temp.path, 'NikkiClash-0.9.5.4-windows-amd64-setup.exe'),
      ).deleteSync();

      const missing =
          'NikkiClash-0.9.5.4-windows-amd64-setup.exe, which is missing';
      expect(releaseContractFailures(temp.path), [
        'in-app updater looks for $missing',
      ]);
    });

    for (final name in const [
      'FlClash-0.9.5-ios-arm64.ipa',
      'FlClash-0.9.5-ohos-arm64.hap',
    ]) {
      test('the upstream template alone lists $name', () async {
        await _writeRelease(temp.path);
        expect(
          releaseNotesAssetNames(_read(releaseNotesTemplate), _version),
          contains(name),
        );
        expect(
          readManifest(temp.path).map((entry) => entry.name),
          isNot(contains(name)),
        );
        expect(releaseContractFailures(temp.path), isEmpty);
      });
    }

    test('requires the Android package in the manifest and on disk', () async {
      await _writeRelease(temp.path);
      const name = 'NikkiClash-0.9.5.4-android-arm64.apk';
      expect(readManifest(temp.path).map((entry) => entry.name), contains(name));
      File(p.join(temp.path, name)).deleteSync();
      expect(releaseContractFailures(temp.path), [
        'in-app updater looks for $name, which is missing',
      ]);
    });

    test('catches a checksum file that misstates an installer', () async {
      await _writeRelease(temp.path);
      final sums = File(p.join(temp.path, 'NikkiClash-0.9.5.4-SHA256SUMS'));
      sums.writeAsStringSync(
        sums
            .readAsLinesSync()
            .map((line) {
              return line.endsWith('android-arm64.apk')
                  ? line.replaceRange(0, 64, '0' * 64)
                  : line;
            })
            .join('\n'),
      );

      const failure =
          'in-app updater finds no matching sha256 for '
          'NikkiClash-0.9.5.4-android-arm64.apk in NikkiClash-0.9.5.4-SHA256SUMS';
      expect(releaseContractFailures(temp.path), [
        failure,
      ]);
    });

    test('catches an installer left from an earlier run that neither list '
        'names', () async {
      await _writeRelease(temp.path);
      const stale = 'NikkiClash-0.9.5.4-android-arm64.apk';
      writeManifest(temp.path, [
        for (final entry in readManifest(temp.path))
          if (entry.name != stale) entry,
      ]);

      expect(File(p.join(temp.path, stale)).existsSync(), isTrue);
      expect(releaseContractFailures(temp.path), [
        'in-app updater finds no sha256 for $stale in the manifest',
      ]);
    });
  });
}
