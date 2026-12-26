part of 'update_dialog_test.dart';

void _browserUpdateTests() {
  const tag = 'v0.9.7.2';
  const apk = 'NikkiClash-0.9.7.2-android-arm64.apk';
  const exe = 'NikkiClash-0.9.7.2-windows-amd64-setup.exe';
  const files = [
    {'name': exe},
    {'name': apk, 'browser_download_url': 'https://example.invalid/untrusted'},
  ];
  late _FeedAdapter downloads;
  late List<Uri> opened;

  setUp(() {
    final oldAsset = resolveSelfUpdateAsset;
    final oldLaunch = launchReleasePage;
    final oldAdapter = request.releaseDio.httpClientAdapter;
    addTearDown(() {
      resolveSelfUpdateAsset = oldAsset;
      launchReleasePage = oldLaunch;
      request.releaseDio.httpClientAdapter = oldAdapter;
    });
    downloads = _FeedAdapter({});
    request.releaseDio.httpClientAdapter = downloads;
    opened = [];
    launchReleasePage = (uri) async {
      opened.add(uri);
      return true;
    };
    resolveSelfUpdateAsset = () => (
      os: ReleaseOs.android,
      arch: ReleaseArch.arm64,
      form: null,
      extension: 'apk',
    );
  });

  Future<void> accept(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(opened, isEmpty);
    await tester.tap(find.widgetWithText(TextButton, 'Download'));
    await tester.pumpAndSettle();
  }

  for (final windows in [false, true]) {
    final name = windows ? exe : apk;
    testWidgets('hands off $name once without fetching it', (tester) async {
      if (windows) {
        resolveSelfUpdateAsset = () => (
          os: ReleaseOs.windows,
          arch: ReleaseArch.amd64,
          form: ReleaseForm.setup,
          extension: 'exe',
        );
      }
      final container = await pumpApp(tester);
      final feed = _serveRelease(_bulletsOnly, tag: tag);
      feed.release['assets'] = files;
      final shown = checkUpdate(container, user: windows);
      await accept(tester);
      await shown;
      expect(opened, [
        Uri.parse('https://github.com/$repository/releases/download/$tag/$name'),
      ]);
      expect(downloads.requests, 0);
      expect(container.read(appUpdateStateProvider), isA<UpdateIdle>());
    });
  }

  testWidgets('a tag-only feed opens its release and holds off other checks', (
    tester,
  ) async {
    final container = await pumpApp(tester);
    final feed = _serveRelease(null, tag: tag);
    final gate = Completer<bool>();
    launchReleasePage = (uri) {
      opened.add(uri);
      return gate.future;
    };
    final shown = checkUpdate(container, user: true);
    await accept(tester);
    expect(container.read(appUpdateStateProvider), isA<UpdatePrompted>());
    await checkUpdate(container, user: true);
    expect(feed.requests, 1);
    expect(opened, [releasePageUri(tag)]);
    gate.complete(true);
    await tester.pumpAndSettle();
    await shown;
    expect(container.read(appUpdateStateProvider), isA<UpdateIdle>());
    expect(downloads.requests, 0);
  });

  for (final throws in [false, true]) {
    testWidgets('offers a link if launching fails (throws $throws)', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      _serveRelease(null, tag: tag).release['assets'] = [
        {'name': exe},
      ];
      launchReleasePage = (uri) async {
        opened.add(uri);
        if (throws) throw PlatformException(code: 'NO_BROWSER');
        return false;
      };
      final shown = checkUpdate(container, user: true);
      await accept(tester);
      expect(opened, [releasePageUri(tag)]);
      expect(find.text('Copy link'), findsOneWidget);
      await tapCancel(tester);
      await shown;
      expect(downloads.requests, 0);
      expect(container.read(appUpdateStateProvider), isA<UpdateIdle>());
    });
  }

  testWidgets('declining an update never opens the browser', (tester) async {
    final container = await pumpApp(tester);
    _serveRelease(null, tag: tag).release['assets'] = files;
    final shown = checkUpdate(container, user: true);
    await tester.pumpAndSettle();
    await tapCancel(tester);
    await shown;
    expect(opened, isEmpty);
    expect(downloads.requests, 0);
    expect(container.read(appUpdateStateProvider), isA<UpdateIdle>());
  });
}
