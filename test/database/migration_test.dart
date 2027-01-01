import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_paths.dart';
import '../helpers/host.dart';

part 'migration_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    final home = await Directory.systemTemp.createTemp('migration');
    addTearDown(() => home.delete(recursive: true));
    await useAppPaths(home);
  });

  test('a new install starts on the preview channel and keeps it', () async {
    final store = await useTestHost();
    final app = store.storedConfig['appSettingProps'] as Map;
    expect(app['updateChannel'], 'pre');
    final saved = store.stored;
    await store.reopen();
    expect(store.stored, saved);
  });

  test('the former theme migrates once, retaining the glass appearance', () async {
    final store = await _migrate(0, 0xFF123456);
    final theme = store.storedConfig['themeProps'] as Map;
    expect(theme['primaryColor'], _pink);
    expect(theme['sidebarBlur'], isFalse);
    expect(theme['liquidGlass'], 'ultra');
    final saved = store.stored;
    await store.reopen();
    expect(store.stored, saved);
  });

  for (final blue in _blues) {
    test('step 6 replaces the old seed $blue and deduplicates pink', () async {
      final store = await _migrate(5, blue);
      _checkTheme(store, _pink, [_pink, blue, 0xFF123456], 'pre');
      await store.reopen();
      _checkTheme(store, _pink, [_pink, blue, 0xFF123456], 'pre');
    });
  }

  for (final color in [0xFFAB1234, 0xFFFF383C, 0xFFF44847, 0xFFFF8D28]) {
    test('step 6 keeps a chosen color $color', () async {
      final store = await _migrate(5, color);
      _checkTheme(store, color, [color, _pink, 0xFF123456], 'pre');
    });
  }

  for (final step in [6, 7, 8, 9]) {
    test('a completed Nikki migration is never replayed from $step', () async {
      final color = _blues.first;
      final store = await _migrate(step, color);
      final channel = step < 7 ? 'pre' : 'stable';
      _checkTheme(store, color, [color, _pink, 0xFF123456], channel);
      final saved = store.stored;
      await store.reopen();
      expect(store.stored, saved);
    });
  }
}
