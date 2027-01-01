import 'dart:ffi' show Abi;

import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/release_asset.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? nameOn(Abi abi, {required bool replaceable}) {
    final asset = selfUpdateAssetFor(abi, replaceable: replaceable);
    return asset == null ? null : updateAssetName('v0.9.4', asset);
  }

  group('selfUpdateAssetFor', () {
    test('names the APK built for the running ABI', () {
      expect(
        nameOn(Abi.androidArm64, replaceable: false),
        'NikkiClash-0.9.4-android-arm64.apk',
      );
      expect(
        nameOn(Abi.androidArm, replaceable: false),
        'NikkiClash-0.9.4-android-armv7.apk',
      );
      expect(
        nameOn(Abi.androidX64, replaceable: false),
        'NikkiClash-0.9.4-android-amd64.apk',
      );
    });

    test('names the Windows installer only for an installed build', () {
      expect(
        nameOn(Abi.windowsX64, replaceable: true),
        'NikkiClash-0.9.4-windows-amd64-setup.exe',
      );
      expect(
        nameOn(Abi.windowsArm64, replaceable: true),
        'NikkiClash-0.9.4-windows-arm64-setup.exe',
      );
      expect(nameOn(Abi.windowsX64, replaceable: false), isNull);
    });

    test('names the macOS dmg only for a bundle the updater can replace', () {
      expect(
        nameOn(Abi.macosArm64, replaceable: true),
        'NikkiClash-0.9.4-macos-arm64.dmg',
      );
      expect(
        nameOn(Abi.macosX64, replaceable: true),
        'NikkiClash-0.9.4-macos-amd64.dmg',
      );
      expect(nameOn(Abi.macosArm64, replaceable: false), isNull);
    });

    test('leaves Linux to the release page', () {
      for (final abi in [Abi.linuxX64, Abi.linuxArm64]) {
        expect(nameOn(abi, replaceable: true), isNull);
      }
    });
  });

  test('asks for the files a rebuild tag published', () {
    final asset = selfUpdateAssetFor(Abi.androidArm64, replaceable: false)!;

    expect(
      updateAssetName('v0.9.4-pre.1+2', asset),
      'NikkiClash-0.9.4-pre.1.2-android-arm64.apk',
    );
    expect(
      updateChecksumsName('v0.9.4-pre.1+2'),
      'NikkiClash-0.9.4-pre.1.2-SHA256SUMS',
    );
  });

  test('names four-segment NikkiClash prerelease assets for Android and Windows', () {
    final androidAsset = selfUpdateAssetFor(Abi.androidArm64, replaceable: false)!;
    final windowsAsset = selfUpdateAssetFor(Abi.windowsX64, replaceable: true)!;

    expect(
      updateAssetName('v0.9.5.3', androidAsset),
      'NikkiClash-0.9.5.3-android-arm64.apk',
    );
    expect(
      updateAssetName('v0.9.5.3', windowsAsset),
      'NikkiClash-0.9.5.3-windows-amd64-setup.exe',
    );
    expect(
      updateChecksumsName('v0.9.5.3'),
      'NikkiClash-0.9.5.3-SHA256SUMS',
    );
  });

  test('browser downloads distinguish installed, portable and Android', () {
    const tag = 'v0.9.8.1';
    for (final (abi, installed, name) in [
      (Abi.windowsX64, true, 'windows-amd64-setup.exe'),
      (Abi.windowsX64, false, 'windows-amd64-portable.zip'),
      (Abi.androidArm64, true, 'android-arm64.apk'),
    ]) {
      expect(
        browserUpdateUri(tag, abi: abi, installed: installed),
        releaseAssetUri(tag, 'NikkiClash-0.9.8.1-$name'),
      );
    }
    for (final bad in ['nightly', 'v1.2.0+1', 'v1.2.0-beta-1']) {
      expect(
        browserUpdateUri(bad, abi: Abi.windowsX64, installed: true),
        releasePageUri(bad),
      );
    }
  });
}
