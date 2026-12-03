import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

/// Miraland Glass Conservatory (奇迹花庭 · 琉璃白金) design tokens.
///
/// Built purely on `flutter/widgets.dart` and `prism_ui` so every surface
/// across Dashboard, Proxies, Profiles, Dock, and Sidebar shares one cohesive
/// pearl-gold (light) / moonlit-plum (dark) aesthetic while keeping high
/// numeric and textual legibility.
@immutable
class NikkiPalette {
  const NikkiPalette._({
    required this.isDark,
    required this.isPureBlack,
    required this.ambientVeil,
    required this.backdropTintTop,
    required this.backdropTintBottom,
    required this.cardFill,
    required this.cardFillStrong,
    required this.cardRimStart,
    required this.cardRimEnd,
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
    required this.moonlightBlue,
    required this.uploadChart,
    required this.downloadChart,
    required this.inkPrimary,
    required this.inkSecondary,
    required this.dockFill,
    required this.dockRim,
    required this.activePillStart,
    required this.activePillEnd,
    required this.onActivePill,
    required this.cardShadows,
    required this.dockShadows,
  });

  factory NikkiPalette.of(BuildContext context) {
    final colorScheme = context.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final surface = SurfaceLevel.page.colorOf(colorScheme);
    final isPureBlack =
        isDark &&
        surface.r == 0 &&
        surface.g == 0 &&
        surface.b == 0;
    if (!isDark) {
      return _light;
    }
    return isPureBlack ? _pureBlackDark : _dark;
  }

  final bool isDark;
  final bool isPureBlack;

  /// Light ambient veil layered above the global backdrop so cards read
  /// effortlessly while preserving ~82–86% of the floral conservatory art.
  final Color ambientVeil;
  final Color backdropTintTop;
  final Color backdropTintBottom;

  /// Translucent pearl / smoked-plum glass card surface.
  final Color cardFill;
  final Color cardFillStrong;

  /// 135° hairline champagne-gold border gradient endpoints.
  final Color cardRimStart;
  final Color cardRimEnd;

  /// Inset sub-block surfaces inside cards (speed tiles, switches, idle chips).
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
  final Color moonlightBlue;

  /// Distinct upload / download wave curves.
  final Color uploadChart;
  final Color downloadChart;

  /// High-contrast inks (WCAG AA/AAA).
  final Color inkPrimary;
  final Color inkSecondary;

  /// Floating navigation dock / sidebar surfaces.
  final Color dockFill;
  final Color dockRim;
  final Color activePillStart;
  final Color activePillEnd;
  final Color onActivePill;

  /// Warm rose-plum (light) or moonlit-indigo (dark) shadows — never muddy grey.
  final List<BoxShadow> cardShadows;
  final List<BoxShadow> dockShadows;

  LinearGradient get activePillGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [activePillStart, activePillEnd],
  );

  LinearGradient get rimGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cardRimStart, cardRimEnd],
  );

  BorderSide get cardBorderSide => BorderSide(
    color: cardRimStart,
    width: 1.0,
  );

  BorderSide get subtleBorderSide => BorderSide(
    color: cardRimEnd,
    width: 0.9,
  );

  static const _light = NikkiPalette._(
    isDark: false,
    isPureBlack: false,
    ambientVeil: Color(0x22FFF8FB),
    backdropTintTop: Color(0x18FCE4F0),
    backdropTintBottom: Color(0x16EDE4FA),
    cardFill: Color(0xD8FFFCFE), // 85% pearl glass
    cardFillStrong: Color(0xEBFFFCFE), // 92% pearl glass
    cardRimStart: Color(0xB8E6C89E), // champagne gold hairline
    cardRimEnd: Color(0x8AF4DFC0),
    tone: Color(0xD4F8EEF4), // warm sakura-pearl inset
    tone2: Color(0xE0F1E6F6), // soft lilac-pearl inset
    rose: Color(0xFFE26D9A),
    roseSoft: Color(0xFFFCE6F0),
    champagne: Color(0xFFC89B54),
    champagneLight: Color(0xFFF4DCA8),
    mint: Color(0xFF3EA684),
    mintContainer: Color(0xFFE1F5EC),
    onMintContainer: Color(0xFF1D6B52),
    coral: Color(0xFFD96875),
    coralContainer: Color(0xFFFDEAEF),
    onCoralContainer: Color(0xFF993545),
    lilac: Color(0xFF9A7BD6),
    moonlightBlue: Color(0xFF6B9EE8),
    uploadChart: Color(0xFFC98BB9), // soft rose-lilac wave
    downloadChart: Color(0xFFE26D9A), // sakura rose wave
    inkPrimary: Color(0xFF2C202B),
    inkSecondary: Color(0xFF6E5A6C),
    dockFill: Color(0xE8FFFCFE),
    dockRim: Color(0xC2E6C89E),
    activePillStart: Color(0xFFE886AD),
    activePillEnd: Color(0xFFE5BE8E),
    onActivePill: Color(0xFFFFFFFF),
    cardShadows: [
      BoxShadow(
        color: Color(0x16B47096),
        offset: Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -4,
      ),
      BoxShadow(
        color: Color(0x0CC89B54),
        offset: Offset(0, 1.5),
        blurRadius: 4,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x26A8648B),
        offset: Offset(0, 10),
        blurRadius: 26,
        spreadRadius: -6,
      ),
      BoxShadow(
        color: Color(0x18C89B54),
        offset: Offset(0, 2),
        blurRadius: 6,
      ),
    ],
  );

  static const _dark = NikkiPalette._(
    isDark: true,
    isPureBlack: false,
    ambientVeil: Color(0x28171126),
    backdropTintTop: Color(0x22261942),
    backdropTintBottom: Color(0x201B2145),
    cardFill: Color(0xCC2A1F42), // 80% smoked plum glass
    cardFillStrong: Color(0xE62E2249), // 90% smoked plum glass
    cardRimStart: Color(0x66EBD2A0), // moonlit champagne gold rim
    cardRimEnd: Color(0x459E82C9),
    tone: Color(0xC7362954), // deep lavender-plum inset
    tone2: Color(0xDB403163),
    rose: Color(0xFFE882B0),
    roseSoft: Color(0xFF45284A),
    champagne: Color(0xFFEBD2A0),
    champagneLight: Color(0xFFF7E5BE),
    mint: Color(0xFF6FE0B8),
    mintContainer: Color(0xFF1D3C3A),
    onMintContainer: Color(0xFFA9F5DA),
    coral: Color(0xFFF59B8F),
    coralContainer: Color(0xFF452436),
    onCoralContainer: Color(0xFFFFD0C9),
    lilac: Color(0xFFBBA2F0),
    moonlightBlue: Color(0xFF7FB8FF),
    uploadChart: Color(0xFF7FB8FF), // moonlight blue wave
    downloadChart: Color(0xFFF09AC0), // dusky rose-gold wave
    inkPrimary: Color(0xFFFAF4FF),
    inkSecondary: Color(0xFFC4B3D9),
    dockFill: Color(0xE0281D40),
    dockRim: Color(0x6EEBD2A0),
    activePillStart: Color(0xFFD67AA8),
    activePillEnd: Color(0xFFD5B382),
    onActivePill: Color(0xFF1E1329),
    cardShadows: [
      BoxShadow(
        color: Color(0x660B0617),
        offset: Offset(0, 8),
        blurRadius: 22,
        spreadRadius: -5,
      ),
      BoxShadow(
        color: Color(0x1AEBD2A0),
        offset: Offset(0, 0.5),
        blurRadius: 3,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x8A080412),
        offset: Offset(0, 12),
        blurRadius: 28,
        spreadRadius: -4,
      ),
      BoxShadow(
        color: Color(0x24EBD2A0),
        offset: Offset(0, 1),
        blurRadius: 6,
      ),
    ],
  );

  static const _pureBlackDark = NikkiPalette._(
    isDark: true,
    isPureBlack: true,
    ambientVeil: Color(0x6E080510),
    backdropTintTop: Color(0x38110B1E),
    backdropTintBottom: Color(0x380B0C18),
    cardFill: Color(0xE614101E),
    cardFillStrong: Color(0xF2191426),
    cardRimStart: Color(0x52EBD2A0),
    cardRimEnd: Color(0x339E82C9),
    tone: Color(0xD91F182E),
    tone2: Color(0xE6281F3B),
    rose: Color(0xFFE882B0),
    roseSoft: Color(0xFF331D38),
    champagne: Color(0xFFEBD2A0),
    champagneLight: Color(0xFFF7E5BE),
    mint: Color(0xFF6FE0B8),
    mintContainer: Color(0xFF15302E),
    onMintContainer: Color(0xFFA9F5DA),
    coral: Color(0xFFF59B8F),
    coralContainer: Color(0xFF3A1D2B),
    onCoralContainer: Color(0xFFFFD0C9),
    lilac: Color(0xFFBBA2F0),
    moonlightBlue: Color(0xFF7FB8FF),
    uploadChart: Color(0xFF7FB8FF),
    downloadChart: Color(0xFFF09AC0),
    inkPrimary: Color(0xFFFAF4FF),
    inkSecondary: Color(0xFFBBAAC9),
    dockFill: Color(0xEB151020),
    dockRim: Color(0x5CEBD2A0),
    activePillStart: Color(0xFFD67AA8),
    activePillEnd: Color(0xFFD5B382),
    onActivePill: Color(0xFF150D1E),
    cardShadows: [
      BoxShadow(
        color: Color(0x80000000),
        offset: Offset(0, 6),
        blurRadius: 18,
        spreadRadius: -4,
      ),
    ],
    dockShadows: [
      BoxShadow(
        color: Color(0x99000000),
        offset: Offset(0, 10),
        blurRadius: 24,
        spreadRadius: -4,
      ),
    ],
  );
}
