import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Miraland Glass Conservatory (奇迹花庭 · 琉璃白金) design tokens v2.
///
/// Crafted to match the storybook cartoon-jewel glass aesthetic: translucent
/// pearl-rose frosted glass with 135° metallic champagne-gold double borders,
/// crisp top specular highlights, warm plum-brown inks (light) and twilight
/// moonlit-plum smoked glass with shimmering rose-gold accents (dark).
@immutable
class NikkiPalette {
  const NikkiPalette._({
    required this.isDark,
    required this.isPureBlack,
    required this.scrimBase,
    required this.ambientVeil,
    required this.backdropTintTop,
    required this.backdropTintBottom,
    required this.cardFill,
    required this.cardFillStrong,
    required this.cardGlassStops,
    required this.cardSelectedStops,
    required this.statusCardStops,
    required this.uploadTileStops,
    required this.downloadTileStops,
    required this.cardRimStart,
    required this.cardRimMid,
    required this.cardRimEnd,
    required this.specularTop,
    required this.specularBottom,
    required this.tone,
    required this.tone2,
    required this.rose,
    required this.roseSoft,
    required this.champagne,
    required this.champagneLight,
    required this.mint,
    required this.mintContainer,
    required this.onMintContainer,
    required this.coral,
    required this.coralContainer,
    required this.onCoralContainer,
    required this.lilac,
    required this.lilacSoft,
    required this.moonlightBlue,
    required this.uploadChart,
    required this.downloadChart,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.dockFill,
    required this.dockRim,
    required this.activePillStart,
    required this.activePillMid,
    required this.activePillEnd,
    required this.onActivePill,
    required this.jewelBtnStops,
    required this.cardShadows,
    required this.dockShadows,
  });

  factory NikkiPalette.of(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final surface = SurfaceLevel.page.colorOf(colorScheme);
    final isPureBlack =
        isDark && surface.r == 0 && surface.g == 0 && surface.b == 0;
    if (!isDark) {
      return _light;
    }
    return isPureBlack ? _pureBlackDark : _dark;
  }

  final bool isDark;
  final bool isPureBlack;

  /// Zero-alpha color whose RGB matches the top edge of the backdrop canvas,
  /// preventing ScaffoldBar's top scroll-fade scrim from ever turning black.
  final Color scrimBase;

  final Color ambientVeil;
  final Color backdropTintTop;
  final Color backdropTintBottom;

  /// Primary translucent pearl / smoked-plum glass card base fill.
  final Color cardFill;
  final Color cardFillStrong;

  /// Multi-stop frosted glass gradients for luminous storybook depth.
  final List<Color> cardGlassStops;
  final List<Color> cardSelectedStops;
  final List<Color> statusCardStops;
  final List<Color> uploadTileStops;
  final List<Color> downloadTileStops;

  /// 135° metallic champagne-gold frame border stops.
  final Color cardRimStart;
  final Color cardRimMid;
  final Color cardRimEnd;

  /// Inner pearl-glass specular highlight rim.
  final Color specularTop;
  final Color specularBottom;

  /// Inset sub-block surfaces inside cards.
  final Color tone;
  final Color tone2;

  /// Core Miraland accents.
  final Color rose;
  final Color roseSoft;
  final Color champagne;
  final Color champagneLight;
  final Color mint;
  final Color mintContainer;
  final Color onMintContainer;
  final Color coral;
  final Color coralContainer;
  final Color onCoralContainer;
  final Color lilac;
  final Color lilacSoft;
  final Color moonlightBlue;

  /// Distinct upload / download wave curves.
  final Color uploadChart;
  final Color downloadChart;

  /// High-contrast storybook inks (warm plum-brown in light, pearl-ivory in dark).
  final Color inkPrimary;
  final Color inkSecondary;

  /// Floating navigation dock / sidebar surfaces.
  final Color dockFill;
  final Color dockRim;
  final Color activePillStart;
  final Color activePillMid;
  final Color activePillEnd;
  final Color onActivePill;

  /// Frosted pearl-champagne AppBar jewel button fill.
  final List<Color> jewelBtnStops;

  /// Warm rose-plum (light) or moonlit-indigo (dark) shadows.
  final List<BoxShadow> cardShadows;
  final List<BoxShadow> dockShadows;

  Color get onRoseSoft =>
      isDark ? champagneLight : Color.lerp(rose, inkPrimary, 0.44)!;

  LinearGradient get activePillGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [activePillStart, activePillMid, activePillEnd],
  );

  LinearGradient get cardGlassGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: cardGlassStops,
  );

  LinearGradient get cardSelectedGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: cardSelectedStops,
  );

  LinearGradient get statusCardGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: statusCardStops,
  );

  LinearGradient get uploadTileGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: uploadTileStops,
  );

  LinearGradient get downloadTileGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: downloadTileStops,
  );

  LinearGradient get jewelButtonGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: jewelBtnStops,
  );

  LinearGradient get rimGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardRimStart, cardRimMid, cardRimEnd, cardRimMid],
  );

  BorderSide get cardBorderSide => BorderSide(color: cardRimMid, width: 1.15);

  BorderSide get subtleBorderSide => BorderSide(color: cardRimEnd, width: 0.95);

  static const _light = NikkiPalette._(
    isDark: false,
    isPureBlack: false,
    scrimBase: Color(0x00FFF6FA),
    ambientVeil: Color(0x14FFF8FB),
    backdropTintTop: Color(0x14FCE9F4),
    backdropTintBottom: Color(0x12EFE7FA),
    cardFill: Color(0xBDFFFCFE), // 74% airy pearl glass
    cardFillStrong: Color(0xE0FFFCFE),
    cardGlassStops: [
      Color(0xCAFFFDFE),
      Color(0xB8FDF2F8),
      Color(0xBCF6EFFC),
    ],
    cardSelectedStops: [
      Color(0xDBFFF5F9),
      Color(0xCEFEEAF3),
      Color(0xD4F8E9F8),
    ],
    statusCardStops: [
      Color(0xCCFFFDFC),
      Color(0xC0FDF4F8),
      Color(0xC2F1FAF5),
    ],
    uploadTileStops: [
      Color(0xBAFFFFFF),
      Color(0xB0F4ECFA),
    ],
    downloadTileStops: [
      Color(0xBAFFFFFF),
      Color(0xB2FCEEF4),
      Color(0xAEECF8F3),
    ],
    cardRimStart: Color(0xE6F7E5BE),
    cardRimMid: Color(0xCDD4A96A),
    cardRimEnd: Color(0xB8EBD4A8),
    specularTop: Color(0xDCFFFFFF),
    specularBottom: Color(0x28FFFFFF),
    tone: Color(0xB5F7ECF3),
    tone2: Color(0xC4F1E4F5),
    rose: Color(0xFFE06E9C),
    roseSoft: Color(0xFFFDE6F1),
    champagne: Color(0xFFC8974E),
    champagneLight: Color(0xFFF6DFB0),
    mint: Color(0xFF3DA582),
    mintContainer: Color(0xFFDDF5EA),
    onMintContainer: Color(0xFF1B694F),
    coral: Color(0xFFD96875),
    coralContainer: Color(0xFFFDE9EE),
    onCoralContainer: Color(0xFF993545),
    lilac: Color(0xFF9D7ED8),
    lilacSoft: Color(0xFFEDE2FA),
    moonlightBlue: Color(0xFF6B9EE8),
    uploadChart: Color(0xFFC486C2),
    downloadChart: Color(0xFFE47A9E),
    inkPrimary: Color(0xFF342433),
    inkSecondary: Color(0xFF725B70),
    dockFill: Color(0xCCFFFCFE),
    dockRim: Color(0xD4DFBA82),
    activePillStart: Color(0xFFE683AE),
    activePillMid: Color(0xFFECA09B),
    activePillEnd: Color(0xFFE2BE8A),
    onActivePill: Color(0xFFFFFFFF),
    jewelBtnStops: [
      Color(0xDEFFFDFE),
      Color(0xC8FBEAF3),
    ],
    cardShadows: [
      BoxShadow(
        color: Color(0x1BB46D95),
        offset: Offset(0, 7),
        blurRadius: 20,
        spreadRadius: -5,
      ),
      BoxShadow(
        color: Color(0x14C8974E),
        offset: Offset(0, 2),
        blurRadius: 6,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x2AA8648B),
        offset: Offset(0, 10),
        blurRadius: 26,
        spreadRadius: -5,
      ),
      BoxShadow(
        color: Color(0x1CC8974E),
        offset: Offset(0, 2),
        blurRadius: 7,
      ),
    ],
  );

  static const _dark = NikkiPalette._(
    isDark: true,
    isPureBlack: false,
    scrimBase: Color(0x001B122E),
    ambientVeil: Color(0x18150E24),
    backdropTintTop: Color(0x1A23163D),
    backdropTintBottom: Color(0x18191D3F),
    cardFill: Color(0xB82A1E43), // 72% twilight smoked plum glass
    cardFillStrong: Color(0xDC2F224B),
    cardGlassStops: [
      Color(0xC2352652),
      Color(0xB4281D40),
      Color(0xBA2D1F47),
    ],
    cardSelectedStops: [
      Color(0xD4492A54),
      Color(0xC83A224B),
      Color(0xCE402752),
    ],
    statusCardStops: [
      Color(0xC4382757),
      Color(0xB82B1E45),
      Color(0xBE29284C),
    ],
    uploadTileStops: [
      Color(0xB53A2B5B),
      Color(0xAE2B2552),
    ],
    downloadTileStops: [
      Color(0xB53D2954),
      Color(0xAE382348),
    ],
    cardRimStart: Color(0x9EF5DFB2),
    cardRimMid: Color(0x75C99E64),
    cardRimEnd: Color(0x5CA98AD4),
    specularTop: Color(0x4AFFEFDC),
    specularBottom: Color(0x0AFFFFFF),
    tone: Color(0xAD362854),
    tone2: Color(0xC2413164),
    rose: Color(0xFFEC84B2),
    roseSoft: Color(0xFF47284E),
    champagne: Color(0xFFEBD2A0),
    champagneLight: Color(0xFFF7E5BE),
    mint: Color(0xFF6EE2BA),
    mintContainer: Color(0xFF1F403D),
    onMintContainer: Color(0xFFA9F6DC),
    coral: Color(0xFFF59B8F),
    coralContainer: Color(0xFF4A2538),
    onCoralContainer: Color(0xFFFFD1CA),
    lilac: Color(0xFFC0A6F5),
    lilacSoft: Color(0xFF3E2D60),
    moonlightBlue: Color(0xFF7FB8FF),
    uploadChart: Color(0xFF83BCFF),
    downloadChart: Color(0xFFF09EC2),
    inkPrimary: Color(0xFFFAF4FF),
    inkSecondary: Color(0xFFCBB9DF),
    dockFill: Color(0xCC271B40),
    dockRim: Color(0x88EBD2A0),
    activePillStart: Color(0xFFD67AA8),
    activePillMid: Color(0xFFDC989C),
    activePillEnd: Color(0xFFD7B684),
    onActivePill: Color(0xFF1F122A),
    jewelBtnStops: [
      Color(0xCC3C2B5C),
      Color(0xBA2B1E45),
    ],
    cardShadows: [
      BoxShadow(
        color: Color(0x6E090414),
        offset: Offset(0, 9),
        blurRadius: 24,
        spreadRadius: -5,
      ),
      BoxShadow(
        color: Color(0x22EBD2A0),
        offset: Offset(0, 0.5),
        blurRadius: 4,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x8C070312),
        offset: Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -4,
      ),
      BoxShadow(
        color: Color(0x28EBD2A0),
        offset: Offset(0, 1),
        blurRadius: 7,
      ),
    ],
  );

  static const _pureBlackDark = NikkiPalette._(
    isDark: true,
    isPureBlack: true,
    scrimBase: Color(0x000A0712),
    ambientVeil: Color(0x6407040E),
    backdropTintTop: Color(0x360F091C),
    backdropTintBottom: Color(0x340A0B16),
    cardFill: Color(0xD8151020),
    cardFillStrong: Color(0xEB1A1428),
    cardGlassStops: [
      Color(0xDE1B142A),
      Color(0xD6130E1F),
      Color(0xDA171124),
    ],
    cardSelectedStops: [
      Color(0xE8321C3A),
      Color(0xDF26162E),
      Color(0xE42B1934),
    ],
    statusCardStops: [
      Color(0xDE1E162F),
      Color(0xD6151022),
      Color(0xDA141A26),
    ],
    uploadTileStops: [
      Color(0xD0211936),
      Color(0xC819152B),
    ],
    downloadTileStops: [
      Color(0xD0261830),
      Color(0xC81E1426),
    ],
    cardRimStart: Color(0x78EBD2A0),
    cardRimMid: Color(0x58BD9259),
    cardRimEnd: Color(0x428F74BA),
    specularTop: Color(0x36FFEFDC),
    specularBottom: Color(0x06FFFFFF),
    tone: Color(0xCC201830),
    tone2: Color(0xDB281F3D),
    rose: Color(0xFFEC84B2),
    roseSoft: Color(0xFF351D3B),
    champagne: Color(0xFFEBD2A0),
    champagneLight: Color(0xFFF7E5BE),
    mint: Color(0xFF6EE2BA),
    mintContainer: Color(0xFF163230),
    onMintContainer: Color(0xFFA9F6DC),
    coral: Color(0xFFF59B8F),
    coralContainer: Color(0xFF3C1D2D),
    onCoralContainer: Color(0xFFFFD1CA),
    lilac: Color(0xFFC0A6F5),
    lilacSoft: Color(0xFF2D2147),
    moonlightBlue: Color(0xFF7FB8FF),
    uploadChart: Color(0xFF83BCFF),
    downloadChart: Color(0xFFF09EC2),
    inkPrimary: Color(0xFFFAF4FF),
    inkSecondary: Color(0xFFBBAAC9),
    dockFill: Color(0xE6140F20),
    dockRim: Color(0x6CEBD2A0),
    activePillStart: Color(0xFFD67AA8),
    activePillMid: Color(0xFFDC989C),
    activePillEnd: Color(0xFFD7B684),
    onActivePill: Color(0xFF150D1E),
    jewelBtnStops: [
      Color(0xDE221936),
      Color(0xD2171124),
    ],
    cardShadows: [
      BoxShadow(
        color: Color(0x88000000),
        offset: Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -4,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x9E000000),
        offset: Offset(0, 10),
        blurRadius: 24,
        spreadRadius: -4,
      ),
    ],
  );
}
