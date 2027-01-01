part of 'migration_test.dart';

const _pink = 0xFFE16A98;
const _blues = [0xFF007AFF, 0xFF0088FF, 0xFF2196F3, 0xFF2E73F5];

Future<TestState> _migrate(int step, int color) => useTestHost({
  'version': 1,
  'upgradeVersion': step,
  'config': jsonEncode({
    'themeProps': {
      'primaryColor': color,
      'primaryColors': [color, _pink, 0xFF123456],
      'sidebarBlur': true,
      'liquidGlass': 'standard',
    },
    'appSettingProps': {
      'updateChannel': 'stable',
      'statusCardStyle': 'classic',
    },
  }),
});

void _checkTheme(TestState store, int primary, List<int> colors, String channel) {
  final config = store.storedConfig;
  final theme = config['themeProps'] as Map;
  final app = config['appSettingProps'] as Map;
  expect(theme['primaryColor'], primary);
  expect(theme['primaryColors'], colors);
  expect(app['updateChannel'], channel);
  expect(app['statusCardStyle'], 'classic');
  expect(store.stored['upgradeVersion'], 9);
}
