import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';

const nikkiUpgrades = <int, Config Function(Config)>{
  6: _migratePrimary,
  7: nikkiInstallDefaults,
};

const _legacyUpstreamBlues = {
  0xFF007AFF,
  0xFF0088FF,
  0xFF2196F3,
  0xFF2E73F5,
};

Config _migratePrimary(Config config) {
  final theme = config.themeProps;
  if (!_legacyUpstreamBlues.contains(theme.primaryColor)) {
    return config;
  }
  return config.copyWith(
    themeProps: theme.copyWith(
      primaryColor: defaultPrimaryColor,
      primaryColors: [
        defaultPrimaryColor,
        for (final color in theme.primaryColors)
          if (color != defaultPrimaryColor) color,
      ],
    ),
  );
}

Config nikkiInstallDefaults(Config config) {
  if (config.appSettingProps.updateChannel == UpdateChannel.pre) {
    return config;
  }
  return config.copyWith(
    appSettingProps: config.appSettingProps.copyWith(
      updateChannel: UpdateChannel.pre,
    ),
  );
}
