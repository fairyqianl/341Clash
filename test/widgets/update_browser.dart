part of 'update_dialog_test.dart';

class _BrowserAction extends UpdateAction {
  @override
  bool get usesBrowser => true;

  @override
  Future<Uri> downloadLink(String tag, {required bool installed}) async =>
      releaseAssetUri(tag, installed ? 'setup.exe' : 'portable.zip');
}

void _browserUpdateTests({required List<Uri> Function() launched}) {
  for (final installed in [true, false]) {
    hostWidgets('opens only a browser when installable=$installed', (tester) async {
      final container = await pumpApp(tester, browser: true);
      widgetStore.run.showUpdate({'installable': installed});
      _find(_bulletsOnly);
      final shown = checkUpdate(container, user: true);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, currentAppLocalizations.goDownload));
      await tester.pump();
      await shown;
      expect(_asked('app_update.download'), isEmpty);
      expect(_asked('app_update.install'), isEmpty);
      expect(launched(), [
        releaseAssetUri('v0.8.96', installed ? 'setup.exe' : 'portable.zip'),
      ]);
      await tester.pumpAndSettle();
    });
  }
}
