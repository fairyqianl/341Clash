import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/ui/nikki/nikki_assets.dart';

abstract final class NikkiIcons {
  static String widgetIconOf(DashboardWidget widget) => switch (widget) {
    DashboardWidget.currentOutbound => NikkiAssets.iconStatus,
    DashboardWidget.networkSpeed => NikkiAssets.iconSpeed,
    DashboardWidget.outboundMode => NikkiAssets.iconOutbound,
    DashboardWidget.vpnButton => NikkiAssets.iconVpn,
    DashboardWidget.tailscale ||
    DashboardWidget.httpsDecryption ||
    DashboardWidget.networkTakeover => NikkiAssets.iconTakeover,
    DashboardWidget.serviceStatus => NikkiAssets.iconService,
    DashboardWidget.profiles => NikkiAssets.iconProfiles,
    DashboardWidget.proxyGroups => NikkiAssets.iconProxyGroups,
    DashboardWidget.httpCapture ||
    DashboardWidget.trafficStatistics ||
    DashboardWidget.connectionStats ||
    DashboardWidget.usageToday => NikkiAssets.iconConnections,
    DashboardWidget.intranetIp => NikkiAssets.iconIntranetIp,
    DashboardWidget.memoryInfo => NikkiAssets.iconMemory,
  };

  static String widgetBadgeOf(DashboardWidget widget) => switch (widget) {
    DashboardWidget.currentOutbound => NikkiAssets.badgeConnect,
    DashboardWidget.networkSpeed => NikkiAssets.badgeSpeed,
    DashboardWidget.outboundMode => NikkiAssets.badgeOutboundMode,
    DashboardWidget.vpnButton => NikkiAssets.badgeVpn,
    DashboardWidget.tailscale ||
    DashboardWidget.httpsDecryption ||
    DashboardWidget.networkTakeover => NikkiAssets.badgeVpn,
    DashboardWidget.serviceStatus => NikkiAssets.badgeService,
    DashboardWidget.profiles => NikkiAssets.badgeProfiles,
    DashboardWidget.proxyGroups => NikkiAssets.badgeProxyGroups,
    DashboardWidget.httpCapture ||
    DashboardWidget.trafficStatistics ||
    DashboardWidget.connectionStats ||
    DashboardWidget.usageToday => NikkiAssets.badgeStats,
    DashboardWidget.intranetIp => NikkiAssets.badgeLanIp,
    DashboardWidget.memoryInfo => NikkiAssets.badgeMemoryClean,
  };

  static String? navIconOf(PageLabel label) => switch (label) {
    PageLabel.dashboard => NikkiAssets.navDashboard,
    PageLabel.proxies => NikkiAssets.navProxies,
    PageLabel.profiles => NikkiAssets.navProfiles,
    PageLabel.requests => NikkiAssets.navRequests,
    PageLabel.tools => NikkiAssets.navTools,
    _ => null,
  };
}
