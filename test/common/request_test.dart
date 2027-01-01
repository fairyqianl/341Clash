import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:fl_clash/common/app_update.dart';
import 'package:flutter_test/flutter_test.dart';

part 'request_adapters.dart';

void main() {
  const tag = 'v0.9.8.1';
  final page = releasePageUri(tag);
  final asset = browserUpdateUri(tag, installed: true, abi: Abi.windowsX64);

  Future<Uri> check(_Probe client, {String version = tag}) =>
      HttpOverrides.runZoned(
        () => browserDownload(version, installed: true, abi: Abi.windowsX64),
        createHttpClient: (_) => client,
      );

  for (final status in [200, 302, 404, 503]) {
    test('browser download checks the asset with HEAD only, HTTP $status', () async {
      final client = _Probe(() async => status);
      expect(asset.host, 'github.com');
      expect(asset.path, endsWith('/NikkiClash-0.9.8.1-windows-amd64-setup.exe'));
      expect(await check(client), status < 400 ? asset : page);
      expect(client.requests, [asset]);
      expect(client.followed, isFalse);
      expect(client.closed, isTrue);
    });
  }

  test('network failure keeps the release link and a retry starts fresh', () async {
    final client = _Probe(() async => throw const SocketException('offline'));
    expect(await check(client), page);
    expect(client.closed, isTrue);
    expect(await check(_Probe(() async => 200)), asset);
  });

  test('an invalid tag never starts a download probe', () async {
    final client = _Probe(() async => 200);
    expect(await check(client, version: 'latest'), releasePageUri('latest'));
    expect(client.requests, isEmpty);
  });

  testWidgets('a stalled request closes at the browser fallback deadline', (
    tester,
  ) async {
    final client = _Probe(() => Completer<int>().future);
    final pending = check(client);
    await tester.pump(const Duration(seconds: 3));
    expect(await pending, page);
    expect(client.closed, isTrue);
  });
}
