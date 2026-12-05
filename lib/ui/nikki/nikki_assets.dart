import 'package:fl_clash/enum/enum.dart';

/// Central registry for all NikkiClash themed visual assets (backdrops,
/// L1 Hero character art, L2 die-cut sticker badges, and L3 vector micro-icons).
abstract final class NikkiAssets {
  // --- Backdrops (9:20 portrait + 16:9 landscape, light & dark) ---
  static const backdropPortraitLight =
      'assets/images/nikki/backdrops/backdrop_portrait_light.png';
  static const backdropPortraitDark =
      'assets/images/nikki/backdrops/backdrop_portrait_dark.png';
  static const backdropLandscapeLight =
      'assets/images/nikki/backdrops/backdrop_landscape_light.png';
  static const backdropLandscapeDark =
      'assets/images/nikki/backdrops/backdrop_landscape_dark.png';

  // --- L1 Hero & Scene Poses (left flower-fairy Nikki master) ---
  static const heroRunning = 'assets/images/nikki/hero/nikki_hero_running.png';
  static const heroIdle = 'assets/images/nikki/hero/nikki_hero_idle.png';
  static const heroError = 'assets/images/nikki/hero/nikki_hero_error.png';
  static const sceneProfiles =
      'assets/images/nikki/hero/nikki_scene_profiles.png';

  // --- L2 Medium Die-Cut Sticker Badges (40–64dp) ---
  static const badgeConnect = 'assets/images/nikki/badges/badge_connect.png';
  static const badgeDisconnect =
      'assets/images/nikki/badges/badge_disconnect.png';
  static const badgeSpeed = 'assets/images/nikki/badges/badge_speed.png';
  static const badgeOutboundMode =
      'assets/images/nikki/badges/badge_outbound_mode.png';
  static const badgeVpn = 'assets/images/nikki/badges/badge_vpn.png';
  static const badgeService = 'assets/images/nikki/badges/badge_service.png';
  static const badgeProfiles = 'assets/images/nikki/badges/badge_profiles.png';
  static const badgeProxyGroups =
      'assets/images/nikki/badges/badge_proxy_groups.png';
  static const badgeStats = 'assets/images/nikki/badges/badge_stats.png';
  static const badgeLanIp = 'assets/images/nikki/badges/badge_lan_ip.png';
  static const badgeMemoryClean =
      'assets/images/nikki/badges/badge_memory_clean.png';

  // --- L3 Micro UI Icons (18–28dp crisp SVG) ---
  static const iconStatus = 'assets/images/nikki/icons/widget_status.svg';
  static const iconSpeed = 'assets/images/nikki/icons/widget_speed.svg';
  static const iconOutbound = 'assets/images/nikki/icons/widget_outbound.svg';
  static const iconVpn = 'assets/images/nikki/icons/widget_vpn.svg';
  static const iconTakeover = 'assets/images/nikki/icons/widget_takeover.svg';
  static const iconService = 'assets/images/nikki/icons/widget_service.svg';
  static const iconProfiles = 'assets/images/nikki/icons/widget_profiles.svg';
  static const iconProxyGroups =
      'assets/images/nikki/icons/widget_proxy_groups.svg';
  static const iconConnections =
      'assets/images/nikki/icons/widget_connections.svg';
  static const iconIntranetIp =
      'assets/images/nikki/icons/widget_intranet_ip.svg';
  static const iconMemory = 'assets/images/nikki/icons/widget_memory.svg';
  static const iconEditSparkle =
      'assets/images/nikki/icons/action_edit_sparkle.svg';

  // --- Navigation Icons (SVG) ---
  static const navDashboard = 'assets/images/nikki/icons/nav_dashboard.svg';
  static const navProxies = 'assets/images/nikki/icons/nav_proxies.svg';
  static const navProfiles = 'assets/images/nikki/icons/nav_profiles.svg';
  static const navRequests = 'assets/images/nikki/icons/nav_requests.svg';
  static const navTools = 'assets/images/nikki/icons/nav_tools.svg';

  // --- 13 Semantic Proxy-Group Floral Emblem SVGs ---
  static const groupInternational =
      'assets/images/nikki/icons/group_international.svg';
  static const groupDomestic = 'assets/images/nikki/icons/group_domestic.svg';
  static const groupDirect = 'assets/images/nikki/icons/group_direct.svg';
  static const groupOther = 'assets/images/nikki/icons/group_other.svg';
  static const groupTelegram = 'assets/images/nikki/icons/group_telegram.svg';
  static const groupAi = 'assets/images/nikki/icons/group_ai.svg';
  static const groupMediaIntl =
      'assets/images/nikki/icons/group_media_intl.svg';
  static const groupMediaCn = 'assets/images/nikki/icons/group_media_cn.svg';
  static const groupApple = 'assets/images/nikki/icons/group_apple.svg';
  static const groupAdblock = 'assets/images/nikki/icons/group_adblock.svg';
  static const groupReject = 'assets/images/nikki/icons/group_reject.svg';
  static const groupAuto = 'assets/images/nikki/icons/group_auto.svg';
  static const groupFallback = 'assets/images/nikki/icons/group_fallback.svg';

  // --- 6 Rotating Generic Botanical-Starlight Proxy-Group SVGs ---
  static const genericGroupIcons = [
    'assets/images/nikki/icons/group_generic_lily.svg',
    'assets/images/nikki/icons/group_generic_whimstar.svg',
    'assets/images/nikki/icons/group_generic_ribbon.svg',
    'assets/images/nikki/icons/group_generic_wreath.svg',
    'assets/images/nikki/icons/group_generic_leaf.svg',
    'assets/images/nikki/icons/group_generic_gem.svg',
  ];

  static String widgetIconOf(DashboardWidget widget) => switch (widget) {
    DashboardWidget.currentOutbound => iconStatus,
    DashboardWidget.networkSpeed => iconSpeed,
    DashboardWidget.outboundMode => iconOutbound,
    DashboardWidget.vpnButton => iconVpn,
    DashboardWidget.networkTakeover => iconTakeover,
    DashboardWidget.serviceStatus => iconService,
    DashboardWidget.profiles => iconProfiles,
    DashboardWidget.proxyGroups => iconProxyGroups,
    DashboardWidget.connectionStats => iconConnections,
    DashboardWidget.intranetIp => iconIntranetIp,
    DashboardWidget.memoryInfo => iconMemory,
  };

  static String widgetBadgeOf(DashboardWidget widget) => switch (widget) {
    DashboardWidget.currentOutbound => badgeConnect,
    DashboardWidget.networkSpeed => badgeSpeed,
    DashboardWidget.outboundMode => badgeOutboundMode,
    DashboardWidget.vpnButton => badgeVpn,
    DashboardWidget.networkTakeover => badgeVpn,
    DashboardWidget.serviceStatus => badgeService,
    DashboardWidget.profiles => badgeProfiles,
    DashboardWidget.proxyGroups => badgeProxyGroups,
    DashboardWidget.connectionStats => badgeStats,
    DashboardWidget.intranetIp => badgeLanIp,
    DashboardWidget.memoryInfo => badgeMemoryClean,
  };

  static String? navIconOf(PageLabel label) => switch (label) {
    PageLabel.dashboard => navDashboard,
    PageLabel.proxies => navProxies,
    PageLabel.profiles => navProfiles,
    PageLabel.requests => navRequests,
    PageLabel.tools => navTools,
    _ => null,
  };
}
