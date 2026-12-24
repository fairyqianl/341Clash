import 'dart:convert';

import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/database/migration.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

part 'migration_fixtures.dart';

void main() {
  group('Migration', () {
    test('returns current config without rewriting storage', () async {
      final configMap = _createConfigMap(
        davProps: const DAVProps(
          uri: 'https://example.com/dav',
          user: 'user',
          password: 'secret',
        ),
      );
      final store = _FakeMigrationStore(
        configMap: configMap,
        version: Migration.currentVersion,
      );

      final config = await Migration(store: store).run();

      expect(config, Config.realFromJson(configMap));
      expect(config.davProps?.password, 'secret');
      expect(store.events, ['getConfigMap', 'getVersion']);
    });

    test(
      'obfuscates a compatible DAV password without a version migration',
      () async {
        final configMap = _createConfigMap(
          davProps: const DAVProps(
            uri: 'https://example.com/dav',
            user: 'user',
          ),
        );
        final davProps = configMap['davProps']! as Map<String, Object?>;
        davProps['password'] = 'secret';
        final store = _FakeMigrationStore(configMap: configMap, version: 1);

        final config = await Migration(store: store).run();

        expect(config.davProps?.user, 'user');
        expect(config.davProps?.password, 'secret');
        expect(store.savedConfig, config);
        expect(store.version, Migration.currentVersion);
        expect(store.events, ['getConfigMap', 'getVersion', 'saveConfig']);
        final savedConfigMap =
            jsonDecode(jsonEncode(store.savedConfig)) as Map<String, Object?>;
        final savedDavProps =
            savedConfigMap['davProps']! as Map<String, Object?>;
        expect(savedDavProps['password'], startsWith('v1.'));
        expect(savedDavProps['password'], isNot(contains('secret')));
      },
    );

    test(
      'commits v0 cleanup and version only after migrated data is saved',
      () async {
        final configMap = <String, Object?>{
          'proxiesStyle': <String, Object?>{},
          'dav': <String, Object?>{
            'uri': 'https://example.com/dav',
            'user': 'user',
            'password': 'secret',
          },
        };
        final store = _FakeMigrationStore(
          configMap: configMap,
          version: 0,
          clashConfigMap: <String, Object?>{'mixed-port': 7890},
        );
        final migration = Migration(
          store: store,
          migrateV0: (configMap) async {
            store.events.add('migrateV0');
            expect(configMap['patchClashConfig'], store.clashConfigMap);
            return MigrationData(
              configMap: _createConfigMap(
                davProps: const DAVProps(
                  uri: 'https://example.com/dav',
                  user: 'user',
                  password: 'secret',
                ),
              ),
            );
          },
        );

        await migration.run();

        expect(store.events, [
          'getConfigMap',
          'getVersion',
          'getClashConfigMap',
          'migrateV0',
          'restore',
          'saveConfig',
          'clearClashConfig',
          'setVersion',
        ]);
        expect(store.savedConfig?.davProps?.password, 'secret');
        expect(store.didClearClashConfig, isTrue);
        expect(store.version, Migration.currentVersion);
      },
    );

    test(
      'preserves legacy clash config when current-shaped data has version zero',
      () async {
        final configMap = _createConfigMap()..remove('patchClashConfig');
        final clashConfigMap = _createClashConfigMap(mixedPort: 1234);
        final store = _FakeMigrationStore(
          configMap: configMap,
          version: 0,
          clashConfigMap: clashConfigMap,
        );

        final config = await Migration(store: store).run();

        expect(config.patchClashConfig.mixedPort, 1234);
        expect(store.savedConfig?.patchClashConfig.mixedPort, 1234);
        expect(store.didClearClashConfig, isTrue);
        expect(store.events, [
          'getConfigMap',
          'getVersion',
          'getClashConfigMap',
          'restore',
          'saveConfig',
          'clearClashConfig',
          'setVersion',
        ]);
      },
    );

    test('does not clear legacy clash config when saving fails', () async {
      final configMap = _createConfigMap()..remove('patchClashConfig');
      final store = _FakeMigrationStore(
        configMap: configMap,
        version: 0,
        clashConfigMap: _createClashConfigMap(mixedPort: 1234),
        configSaveResult: false,
      );

      await expectLater(
        Migration(store: store).run(),
        throwsA(isA<StateError>()),
      );

      expect(store.didClearClashConfig, isFalse);
      expect(store.version, 0);
      expect(store.events, [
        'getConfigMap',
        'getVersion',
        'getClashConfigMap',
        'restore',
        'saveConfig',
        'isAvailable',
      ]);
    });

    test('starts with defaults when the store cannot be opened', () async {
      final store = _FakeMigrationStore(
        configMap: null,
        version: 0,
        upgradeVersion: 0,
        configSaveResult: false,
        available: false,
      );

      final config = await Migration(store: store).run();

      expect(config, isNotNull);
      expect(store.upgradeVersion, 0);
      expect(store.didClearClashConfig, isFalse);
      expect(store.version, 0);
      expect(store.events, [
        'getConfigMap',
        'getVersion',
        'getClashConfigMap',
        'restore',
        'saveConfig',
        'isAvailable',
      ]);
    });

    group('upgrade', () {
      Map<String, Object?> customized() =>
          _createConfigMap()
            ..['themeProps'] = {
              'primaryColor': 0xFF123456,
              'primaryColors': [0xFF795548, 0xFF123456],
              'schemeVariant': 'tonalSpot',
              'themeMode': 'dark',
              'pureBlack': true,
              'liquidGlass': true,
              'systemFontFamily': 'Beta Serif',
            };

      test('starts theme colors over once and keeps the rest', () async {
        final store = _FakeMigrationStore(
          configMap: customized(),
          version: Migration.currentVersion,
          upgradeVersion: 0,
        );

        final config = await Migration(store: store).run();

        final theme = config.themeProps;
        expect(theme.primaryColor, defaultPrimaryColor);
        expect(theme.primaryColors, defaultPrimaryColors);
        expect(theme.colorStyle, ColorStyle.vivid);
        expect(theme.themeMode, ThemeMode.dark);
        expect(theme.pureBlack, isTrue);
        expect(theme.liquidGlass, LiquidGlassMode.ultra);
        expect(theme.fontFamily, 'Beta Serif');
        expect(store.savedConfig, config);
        expect(store.version, Migration.currentVersion);
        expect(store.upgradeVersion, Migration.upgradeVersion);
        expect(store.events, [
          'getConfigMap',
          'getVersion',
          'saveConfig',
          'setUpgradeVersion',
        ]);

        final later = _FakeMigrationStore(
          configMap: jsonDecode(
            jsonEncode(config.copyWith.themeProps(primaryColor: 0xFF123456)),
          ),
          version: store.version,
          upgradeVersion: store.upgradeVersion,
        );
        final kept = await Migration(store: later).run();

        expect(kept.themeProps.primaryColor, 0xFF123456);
        expect(later.events, ['getConfigMap', 'getVersion']);
      });

      test('keeps standard glass on the ultra tier it became, once', () async {
        Future<LiquidGlassMode> upgrade(String mode, int from) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)['liquidGlass'] =
              mode;
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps.liquidGlass;
        }

        expect(await upgrade('standard', 1), LiquidGlassMode.ultra);
        expect(await upgrade('none', 1), LiquidGlassMode.none);
        expect(await upgrade('standard', 2), LiquidGlassMode.standard);
      });

      test('moves presets picked before to the current system colors, '
          'once', () async {
        Future<ThemeProps> upgrade(int from) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)
            ..['primaryColor'] = 0xFFFF9500
            ..['primaryColors'] = [
              0xFF007AFF,
              0xFFAF52DE,
              0xFFCB30E0,
              0xFFFF9500,
              0xFF123456,
            ];
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps;
        }

        final moved = await upgrade(2);
        expect(moved.primaryColor, 0xFFFF8D28);
        expect(moved.primaryColors, [
          0xFF007AFF,
          0xFFCB30E0,
          0xFFFF8D28,
          0xFF123456,
        ]);
        expect((await upgrade(3)).primaryColor, 0xFFFF9500);
      });

      test('Nikki preserves custom palettes and migrates old blue seeds', () async {
        const formerColors = [
          0xFF007AFF,
          0xFFCB30E0,
          0xFFFF2D55,
          0xFFFF383C,
          0xFFFF8D28,
          0xFFFFCC00,
          0xFF34C759,
          0xFF8E8E93,
        ];
        Future<ThemeProps> upgrade(
          int from, {
          int? color = 0xFF007AFF,
          List<int> colors = formerColors,
        }) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)
            ..['primaryColor'] = color
            ..['primaryColors'] = colors;
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps;
        }

        final followed = await upgrade(5);
        expect(followed.primaryColor, defaultPrimaryColor);
        expect(followed.primaryColors, defaultPrimaryColors);

        final picked = await upgrade(5, color: 0xFF34C759);
        expect(picked.primaryColor, 0xFF34C759);
        expect(picked.primaryColors, formerColors);

        final own = await upgrade(5, colors: const [0xFF007AFF, 0xFF123456]);
        expect(own.primaryColor, defaultPrimaryColor);
        expect(own.primaryColors, [
          defaultPrimaryColor,
          0xFF007AFF,
          0xFF123456,
        ]);

        final system = await upgrade(5, color: null);
        expect(system.primaryColor, isNull);

        expect((await upgrade(6)).primaryColor, 0xFF007AFF);
      });

      test('keeps the chosen vermilion as well as '
          'every other color', () async {
        Future<ThemeProps> upgrade(int from, int? color) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)
            ..['primaryColor'] = color
            ..['primaryColors'] = [0xFFF04D13, 0xFF007AFF, 0xFF123456];
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps;
        }

        final followed = await upgrade(7, 0xFFF04D13);
        expect(followed.primaryColor, 0xFFF04D13);
        expect(followed.primaryColors, [
          0xFFF04D13,
          0xFF007AFF,
          0xFF123456,
        ]);
        expect((await upgrade(7, 0xFF123456)).primaryColor, 0xFF123456);
        expect((await upgrade(7, null)).primaryColor, isNull);
        expect((await upgrade(8, 0xFFF04D13)).primaryColor, 0xFFF04D13);
      });

      group('the Nikki system red preset', () {
        Future<ThemeProps> upgrade(
          int color,
          List<int> colors, {
          int from = 8,
        }) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)
            ..['primaryColor'] = color
            ..['primaryColors'] = colors;
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps;
        }

        test('keeps the existing preset list', () async {
          final theme = await upgrade(0xFF007AFF, const [
            defaultPrimaryColor,
            0xFF007AFF,
            0xFFFF383C,
            0xFF007AFF,
          ]);
          expect(theme.primaryColor, 0xFF007AFF);
          expect(theme.primaryColors, [defaultPrimaryColor, 0xFF007AFF, 0xFFFF383C, 0xFF007AFF]);
        });

        test('stays selected when picked', () async {
          final theme = await upgrade(0xFFFF383C, const [
            0xFF007AFF,
            0xFFFF383C,
          ]);
          expect(theme.primaryColor, 0xFFFF383C);
          expect(theme.primaryColors, [0xFF007AFF, 0xFFFF383C]);
        });

        test('leaves a theme without it alone, as does a later '
            'launch', () async {
          const colors = [0xFF007AFF, 0xFF123456];
          final theme = await upgrade(0xFF123456, colors);
          expect(theme.primaryColor, 0xFF123456);
          expect(theme.primaryColors, colors);

          final later = await upgrade(0xFFFF383C, const [0xFFFF383C], from: 9);
          expect(later.primaryColor, 0xFFFF383C);
          expect(later.primaryColors, [0xFFFF383C]);
        });
      });

      test('channel migration preserves the chosen status card', () async {
        final configMap = _createConfigMap()
          ..['appSettingProps'] = {'statusCardStyle': 'classic'};
        final store = _FakeMigrationStore(
          configMap: configMap,
          version: Migration.currentVersion,
          upgradeVersion: 6,
        );

        final moved = await Migration(store: store).run();

        expect(moved.appSettingProps.statusCardStyle, StatusCardStyle.classic);
        expect(store.savedConfig, moved);

        final later = _FakeMigrationStore(
          configMap: jsonDecode(
            jsonEncode(
              moved.copyWith.appSettingProps(
                statusCardStyle: StatusCardStyle.classic,
              ),
            ),
          ),
          version: store.version,
          upgradeVersion: store.upgradeVersion,
        );
        final kept = await Migration(store: later).run();

        expect(kept.appSettingProps.statusCardStyle, StatusCardStyle.classic);
        expect(later.events, ['getConfigMap', 'getVersion']);
      });

      test('turns off the sidebar blur releases stored unseen, once', () async {
        Future<bool> upgrade(int from) async {
          final configMap = _createConfigMap();
          (configMap['themeProps']! as Map<String, Object?>)['sidebarBlur'] =
              true;
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return (await Migration(store: store).run()).themeProps.sidebarBlur;
        }

        expect(await upgrade(3), isFalse);
        expect(await upgrade(4), isTrue);
      });

      test('replaces the former default hosts it finds, once', () async {
        Future<Config> upgrade(int from) async {
          final configMap = _createConfigMap()
            ..['networkProps'] = {
              'bypassDomain': ['localhost', '172.19.*', '172.2*', '172.30.*'],
            }
            ..['patchClashConfig'] = {
              'dns': {
                'fake-ip-filter': [
                  'dns.msftnsci.com',
                  'www.msftnsci.com',
                  'www.msftconnecttest.com',
                  '+.lan',
                ],
              },
            };
          final store = _FakeMigrationStore(
            configMap: configMap,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          return Migration(store: store).run();
        }

        final fixed = await upgrade(4);
        expect(fixed.networkProps.bypassDomain, [
          'localhost',
          '172.19.*',
          for (var i = 0; i < 10; i++) '172.2$i.*',
          '172.30.*',
        ]);
        expect(fixed.patchClashConfig.dns.fakeIpFilter, [
          'dns.msftncsi.com',
          'www.msftncsi.com',
          'www.msftconnecttest.com',
          '+.lan',
        ]);
        final kept = await upgrade(5);
        expect(kept.networkProps.bypassDomain, contains('172.2*'));
        expect(
          kept.patchClashConfig.dns.fakeIpFilter,
          contains('dns.msftnsci.com'),
        );
      });

      test('replaces each list\'s own former defaults only, keeping the rest '
          'of it as it was', () async {
        final configMap = _createConfigMap()
          ..['networkProps'] = {
            'bypassDomain': [
              'dns.msftnsci.com',
              'localhost',
              '172.2*',
              '172.25.*',
              'localhost',
            ],
          }
          ..['patchClashConfig'] = {
            'dns': {
              'fake-ip-filter': [
                '172.2*',
                'www.msftnsci.com',
                '+.lan',
                '+.lan',
              ],
            },
          };
        final store = _FakeMigrationStore(
          configMap: configMap,
          version: Migration.currentVersion,
          upgradeVersion: 4,
        );

        final config = await Migration(store: store).run();

        expect(config.networkProps.bypassDomain, [
          'dns.msftnsci.com',
          'localhost',
          for (var i = 0; i < 10; i++)
            if (i != 5) '172.2$i.*',
          '172.25.*',
          'localhost',
        ]);
        expect(config.patchClashConfig.dns.fakeIpFilter, [
          '172.2*',
          'www.msftncsi.com',
          '+.lan',
          '+.lan',
        ]);
      });

      test('upgrades the old seed and channel without losing profiles', () async {
        final map = _createConfigMap()..['currentProfileId'] = 42;
        (map['themeProps']! as Map<String, Object?>)
          ..['primaryColor'] = 0xFF007AFF
          ..['primaryColors'] = [0xFF007AFF, defaultPrimaryColor, 0xFF123456];
        final store = _FakeMigrationStore(
          configMap: map,
          version: Migration.currentVersion,
          upgradeVersion: 5,
        );

        final config = await Migration(store: store).run();
        expect(config.currentProfileId, 42);
        expect(config.themeProps.primaryColor, defaultPrimaryColor);
        expect(config.themeProps.primaryColors, [
          defaultPrimaryColor,
          0xFF007AFF,
          0xFF123456,
        ]);
        expect(config.appSettingProps.updateChannel, UpdateChannel.pre);
        expect(store.upgradeVersion, Migration.upgradeVersion);
        expect(store.savedConfig, config);
      });

      test('a custom primary survives the step from 5', () async {
        final store = _FakeMigrationStore(
          configMap: customized(),
          version: Migration.currentVersion,
          upgradeVersion: 5,
        );
        final config = await Migration(store: store).run();
        expect(config.themeProps.primaryColor, 0xFF123456);
        expect(config.appSettingProps.updateChannel, UpdateChannel.pre);
      });

      test('keeps both former upstream reds and the chosen channel', () async {
        const colors = [0xFFF04D13, 0xFFFF383C, 0xFF123456];
        for (final picked in colors) {
          final map = _createConfigMap();
          (map['themeProps']! as Map<String, Object?>)
            ..['primaryColor'] = picked
            ..['primaryColors'] = [...colors];
          final store = _FakeMigrationStore(
            configMap: map,
            version: Migration.currentVersion,
            upgradeVersion: 7,
          );
          final config = await Migration(store: store).run();
          expect(config.themeProps.primaryColor, picked);
          expect(config.themeProps.primaryColors, colors);
          expect(config.appSettingProps.updateChannel, UpdateChannel.stable);
        }
      });

      test('never replays a completed Nikki step', () async {
        for (final from in [6, 7, 8, 9, Migration.upgradeVersion + 1]) {
          final map = _createConfigMap();
          (map['themeProps']! as Map<String, Object?>)['primaryColor'] =
              0xFF007AFF;
          final store = _FakeMigrationStore(
            configMap: map,
            version: Migration.currentVersion,
            upgradeVersion: from,
          );
          final config = await Migration(store: store).run();
          expect(config.themeProps.primaryColor, 0xFF007AFF);
          expect(
            config.appSettingProps.updateChannel,
            from == 6 ? UpdateChannel.pre : UpdateChannel.stable,
          );
          if (from >= Migration.upgradeVersion) {
            expect(store.savedConfig, isNull);
            expect(store.upgradeVersion, from);
          }
        }
      });

      test('a new install persists the preview channel in one write', () async {
        final store = _FakeMigrationStore(
          configMap: null,
          version: 0,
          upgradeVersion: 0,
        );

        final config = await Migration(store: store).run();

        expect(config.themeProps, defaultThemeProps);
        expect(config.appSettingProps.updateChannel, UpdateChannel.pre);
        expect(store.savedConfig, config);
        expect(config.appSettingProps.statusCardStyle, StatusCardStyle.bloom);
        expect(store.upgradeVersion, Migration.upgradeVersion);
        expect(
          store.events.where((event) => event == 'saveConfig'),
          hasLength(1),
        );
      });

      test('waits for the next launch when saving fails', () async {
        final store = _FakeMigrationStore(
          configMap: customized(),
          version: Migration.currentVersion,
          upgradeVersion: 0,
          configSaveResult: false,
        );

        final config = await Migration(store: store).run();

        expect(config.themeProps.primaryColor, 0xFF123456);
        expect(store.upgradeVersion, 0);
        final retry = _FakeMigrationStore(
          configMap: store.configMap,
          version: store.version,
          upgradeVersion: store.upgradeVersion,
        );
        final upgraded = await Migration(store: retry).run();
        expect(upgraded.appSettingProps.updateChannel, UpdateChannel.pre);
        expect(retry.upgradeVersion, Migration.upgradeVersion);
      });
    });

    test('keeps what it can read of a damaged current config', () async {
      final configMap = _createConfigMap()
        ..['currentProfileId'] = 7
        ..['excludeSSIDs'] = 'home';
      final store = _FakeMigrationStore(
        configMap: configMap,
        version: Migration.currentVersion,
      );

      final config = await Migration(store: store).run();

      expect(config.currentProfileId, 7);
      expect(config.excludeSSIDs, isEmpty);
      expect(store.events, ['getConfigMap', 'getVersion']);
    });

    test('keeps the current version when password obfuscation fails', () async {
      final configMap = _createConfigMap(
        davProps: const DAVProps(uri: 'https://example.com/dav', user: 'user'),
      );
      final davProps = configMap['davProps']! as Map<String, Object?>;
      davProps['password'] = 'secret';
      final store = _FakeMigrationStore(
        configMap: configMap,
        version: Migration.currentVersion,
        configSaveResult: false,
      );

      await expectLater(
        Migration(store: store).run(),
        throwsA(isA<StateError>()),
      );

      expect(store.events, ['getConfigMap', 'getVersion', 'saveConfig']);
      expect(store.version, Migration.currentVersion);
    });
  });
}
