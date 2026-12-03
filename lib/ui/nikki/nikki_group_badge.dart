import 'dart:math' as math;

import 'package:fl_clash/enum/enum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

typedef _MedallionStyle = ({
  String asset,
  Color lightBg,
  Color lightDeep,
  Color lightInk,
  Color darkBg,
  Color darkDeep,
  Color darkInk,
});

/// Two-layer Miraland 3D enamel floral brooch medallions for proxy groups:
///
/// 1. **Semantic matching** across 13 curated categories (covering 100% of
///    common Clash / airport group names: 国际流量, 国内流量, 其他流量, Telegram,
///    OpenAI/AI, 国际流媒体, 国内流媒体, 苹果流量, 广告流量, 屏蔽流量, 直接连接,
///    自动选择/url-test, 故障转移/fallback).
/// 2. **6-color rotating generic Nikki botanical-starlight medallions** for
///    unknown or custom airport brand groups (e.g. `nvenix`), rotating cleanly
///    by list index so adjacent rows always look vibrant and harmonious.
class NikkiGroupBadge extends StatelessWidget {
  const NikkiGroupBadge({
    super.key,
    required this.name,
    this.groupType,
    this.indexHint,
    required this.size,
    this.ring,
    this.plain = false,
  });

  final String name;
  final GroupType? groupType;
  final int? indexHint;
  final double size;
  final Color? ring;
  final bool plain;

  static const _semanticStyles = <String, _MedallionStyle>{
    'mediaIntl': (
      asset: NikkiAssets.groupMediaIntl,
      lightBg: Color(0xFFFCD9E8),
      lightDeep: Color(0xFFEBAAC6),
      lightInk: Color(0xFFB54171),
      darkBg: Color(0xFF5D2B4F),
      darkDeep: Color(0xFF3E1C38),
      darkInk: Color(0xFFFFB2D1),
    ),
    'mediaCn': (
      asset: NikkiAssets.groupMediaCn,
      lightBg: Color(0xFFFEE2D2),
      lightDeep: Color(0xFFF0BCA1),
      lightInk: Color(0xFFB85B37),
      darkBg: Color(0xFF5A3333),
      darkDeep: Color(0xFF3E2125),
      darkInk: Color(0xFFFFC5A8),
    ),
    'ai': (
      asset: NikkiAssets.groupAi,
      lightBg: Color(0xFFFCEBC4),
      lightDeep: Color(0xFFE9CA88),
      lightInk: Color(0xFF9F6D22),
      darkBg: Color(0xFF59442E),
      darkDeep: Color(0xFF3C2D1F),
      darkInk: Color(0xFFFBE1A4),
    ),
    'telegram': (
      asset: NikkiAssets.groupTelegram,
      lightBg: Color(0xFFDAE6FE),
      lightDeep: Color(0xFFB4C9F5),
      lightInk: Color(0xFF4365B0),
      darkBg: Color(0xFF314170),
      darkDeep: Color(0xFF212C50),
      darkInk: Color(0xFFB3D0FF),
    ),
    'apple': (
      asset: NikkiAssets.groupApple,
      lightBg: Color(0xFFF1E2F1),
      lightDeep: Color(0xFFD9C0DB),
      lightInk: Color(0xFF7B5077),
      darkBg: Color(0xFF4C375D),
      darkDeep: Color(0xFF352444),
      darkInk: Color(0xFFECD0F1),
    ),
    'adblock': (
      asset: NikkiAssets.groupAdblock,
      lightBg: Color(0xFFEEDBF9),
      lightDeep: Color(0xFFD2B4EB),
      lightInk: Color(0xFF784BA8),
      darkBg: Color(0xFF4B326B),
      darkDeep: Color(0xFF33214B),
      darkInk: Color(0xFFDDC0FF),
    ),
    'reject': (
      asset: NikkiAssets.groupReject,
      lightBg: Color(0xFFFCD8E0),
      lightDeep: Color(0xFFEBACBA),
      lightInk: Color(0xFFB13E56),
      darkBg: Color(0xFF5E2B41),
      darkDeep: Color(0xFF401C2E),
      darkInk: Color(0xFFFFB0BD),
    ),
    'direct': (
      asset: NikkiAssets.groupDirect,
      lightBg: Color(0xFFD3F1EC),
      lightDeep: Color(0xFFA6DDD4),
      lightInk: Color(0xFF237F74),
      darkBg: Color(0xFF254D52),
      darkDeep: Color(0xFF1A373C),
      darkInk: Color(0xFF9EEFE6),
    ),
    'domestic': (
      asset: NikkiAssets.groupDomestic,
      lightBg: Color(0xFFD5F1E3),
      lightDeep: Color(0xFFAADCC4),
      lightInk: Color(0xFF267D5C),
      darkBg: Color(0xFF264C45),
      darkDeep: Color(0xFF1A3733),
      darkInk: Color(0xFFA4F0CF),
    ),
    'fallback': (
      asset: NikkiAssets.groupFallback,
      lightBg: Color(0xFFD9F0DF),
      lightDeep: Color(0xFFB0DABA),
      lightInk: Color(0xFF397C4F),
      darkBg: Color(0xFF2D4D40),
      darkDeep: Color(0xFF1F382F),
      darkInk: Color(0xFFB0EFC2),
    ),
    'auto': (
      asset: NikkiAssets.groupAuto,
      lightBg: Color(0xFFFEEDBE),
      lightDeep: Color(0xFFECCA82),
      lightInk: Color(0xFFA7731D),
      darkBg: Color(0xFF5C472D),
      darkDeep: Color(0xFF3F301E),
      darkInk: Color(0xFFFCE4A4),
    ),
    'other': (
      asset: NikkiAssets.groupOther,
      lightBg: Color(0xFFE6DCFA),
      lightDeep: Color(0xFFC6B6ED),
      lightInk: Color(0xFF644BA6),
      darkBg: Color(0xFF41336C),
      darkDeep: Color(0xFF2D224D),
      darkInk: Color(0xFFD4C4FF),
    ),
    'international': (
      asset: NikkiAssets.groupInternational,
      lightBg: Color(0xFFFCD8EA),
      lightDeep: Color(0xFFECAAC9),
      lightInk: Color(0xFFBC4677),
      darkBg: Color(0xFF5C2D56),
      darkDeep: Color(0xFF3E1D3D),
      darkInk: Color(0xFFFFB2D4),
    ),
  };

  static const _genericPalette = <({
    Color lightBg,
    Color lightDeep,
    Color lightInk,
    Color darkBg,
    Color darkDeep,
    Color darkInk,
  })>[
    (
      lightBg: Color(0xFFFCD9EA),
      lightDeep: Color(0xFFEBAAC9),
      lightInk: Color(0xFFBC4777),
      darkBg: Color(0xFF5A2C52),
      darkDeep: Color(0xFF3D1D3A),
      darkInk: Color(0xFFFFB2D4),
    ),
    (
      lightBg: Color(0xFFE7DDFB),
      lightDeep: Color(0xFFC8B8EE),
      lightInk: Color(0xFF6B4FA9),
      darkBg: Color(0xFF42346E),
      darkDeep: Color(0xFF2D224E),
      darkInk: Color(0xFFD7C7FF),
    ),
    (
      lightBg: Color(0xFFD5F1E5),
      lightDeep: Color(0xFFAADCC7),
      lightInk: Color(0xFF277F5F),
      darkBg: Color(0xFF264D47),
      darkDeep: Color(0xFF1A3734),
      darkInk: Color(0xFFA4F0D1),
    ),
    (
      lightBg: Color(0xFFFCEBC4),
      lightDeep: Color(0xFFEACA88),
      lightInk: Color(0xFFA37024),
      darkBg: Color(0xFF5A452E),
      darkDeep: Color(0xFF3D2E1E),
      darkInk: Color(0xFFFBE2A4),
    ),
    (
      lightBg: Color(0xFFDBE6FE),
      lightDeep: Color(0xFFB5CAF5),
      lightInk: Color(0xFF4466B0),
      darkBg: Color(0xFF324171),
      darkDeep: Color(0xFF222D51),
      darkInk: Color(0xFFB5D1FF),
    ),
    (
      lightBg: Color(0xFFFEE2D2),
      lightDeep: Color(0xFFF0BCA0),
      lightInk: Color(0xFFB65E3B),
      darkBg: Color(0xFF5A3435),
      darkDeep: Color(0xFF3E2226),
      darkInk: Color(0xFFFFC8AC),
    ),
  ];

  static _MedallionStyle _resolve(
    String rawName,
    GroupType? type,
    int? indexHint,
  ) {
    final lower = rawName.toLowerCase();

    bool hasAny(List<String> keywords) =>
        keywords.any((k) => lower.contains(k));

    if (hasAny(['国内流媒体', 'bilibili', '哔哩', '爱奇艺', 'iqiyi', '腾讯视频', '网易云'])) {
      return _semanticStyles['mediaCn']!;
    }
    if (hasAny([
      '国际流媒体',
      '流媒体',
      'netflix',
      'youtube',
      'disney',
      'spotify',
      'tiktok',
      'hbo',
      'media',
      'emby',
      'bahamut',
    ])) {
      return _semanticStyles['mediaIntl']!;
    }
    if (hasAny(['openai', 'chatgpt', 'claude', 'gemini', 'copilot', 'aigc']) ||
        RegExp(r'(^|[^a-z])ai($|[^a-z])').hasMatch(lower)) {
      return _semanticStyles['ai']!;
    }
    if (hasAny(['telegram', '电报']) ||
        RegExp(r'(^|[^a-z])tg($|[^a-z])').hasMatch(lower)) {
      return _semanticStyles['telegram']!;
    }
    if (hasAny(['苹果', 'apple', 'icloud'])) {
      return _semanticStyles['apple']!;
    }
    if (hasAny(['广告', 'adblock', 'adguard', 'hijacking', '净化', '去广告'])) {
      return _semanticStyles['adblock']!;
    }
    if (hasAny(['屏蔽', 'reject', 'block', '拦截', '拒绝'])) {
      return _semanticStyles['reject']!;
    }
    if (hasAny(['直连', '直接连接', 'direct'])) {
      return _semanticStyles['direct']!;
    }
    if (hasAny(['国内', 'china', '大陆', '回国']) ||
        RegExp(r'(^|[^a-z])cn($|[^a-z])').hasMatch(lower)) {
      return _semanticStyles['domestic']!;
    }
    if (type == GroupType.Fallback || hasAny(['故障转移', '故障', 'fallback', '备援'])) {
      return _semanticStyles['fallback']!;
    }
    if (type == GroupType.URLTest ||
        hasAny(['自动选择', '自动', 'auto', 'urltest', '测速'])) {
      return _semanticStyles['auto']!;
    }
    if (hasAny(['其他', '漏网', 'final', 'other', '兜底'])) {
      return _semanticStyles['other']!;
    }
    if (hasAny(['国际', 'proxy', '节点选择', '节点列表', '全球', 'global', '出国'])) {
      return _semanticStyles['international']!;
    }

    final slot = (indexHint ?? _stableHash(rawName)) % _genericPalette.length;
    final swatch = _genericPalette[slot];
    final icon = NikkiAssets.genericGroupIcons[slot];
    return (
      asset: icon,
      lightBg: swatch.lightBg,
      lightDeep: swatch.lightDeep,
      lightInk: swatch.lightInk,
      darkBg: swatch.darkBg,
      darkDeep: swatch.darkDeep,
      darkInk: swatch.darkInk,
    );
  }

  static int _stableHash(String value) {
    var hash = 2166136261;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }

  @override
  Widget build(BuildContext context) {
    final palette = NikkiPalette.of(context);
    final style = _resolve(name, groupType, indexHint);
    final bg = palette.isDark ? style.darkBg : style.lightBg;
    final deep = palette.isDark ? style.darkDeep : style.lightDeep;
    final ink = palette.isDark ? style.darkInk : style.lightInk;

    final svg = SvgPicture.asset(
      style.asset,
      width: size * (plain ? 0.72 : 0.54),
      height: size * (plain ? 0.72 : 0.54),
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
    );

    if (plain) {
      return SizedBox.square(dimension: size, child: Center(child: svg));
    }

    return CustomPaint(
      painter: _FloralMedallionPainter(
        color: bg,
        deepColor: deep,
        rim: palette.isDark
            ? palette.champagne.withValues(alpha: 0.56)
            : palette.champagne.withValues(alpha: 0.72),
        isDark: palette.isDark,
        outerRing: ring,
      ),
      child: SizedBox.square(dimension: size, child: Center(child: svg)),
    );
  }
}

/// Smooth 8-petal Miraland floral medallion normalized inside the 0..1 square.
Path _buildFloralMedallionPath() {
  const petals = 8;
  const samples = 96;
  const cx = 0.5;
  const cy = 0.5;
  const baseRadius = 0.43;
  const petalAmplitude = 0.052;
  final path = Path();
  for (var i = 0; i <= samples; i++) {
    final theta = (i / samples) * math.pi * 2;
    final r = baseRadius + petalAmplitude * math.cos(petals * theta);
    final x = cx + r * math.cos(theta);
    final y = cy + r * math.sin(theta);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

final _medallionPath = _buildFloralMedallionPath();

class _FloralMedallionPainter extends CustomPainter {
  const _FloralMedallionPainter({
    required this.color,
    required this.deepColor,
    required this.rim,
    required this.isDark,
    this.outerRing,
  });

  final Color color;
  final Color deepColor;
  final Color rim;
  final bool isDark;
  final Color? outerRing;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width, size.height);

    // 1. Subtle tinted enamel drop shadow
    canvas.drawPath(
      _medallionPath.shift(const Offset(0, 0.032)),
      Paint()
        ..color = (isDark
                ? const Color(0x6606030E)
                : deepColor.withValues(alpha: 0.42))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.045),
    );

    // 2. Optional stack separation ring (for overlapping icon stacks)
    if (outerRing case final ringColor?) {
      canvas.drawPath(
        _medallionPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2 / size.width
          ..color = ringColor,
      );
    }

    // 3. 3D glossy radial enamel jewel body
    final highlight = Color.lerp(color, const Color(0xFFFFFFFF), isDark ? 0.24 : 0.68)!;
    canvas.drawPath(
      _medallionPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 0.92,
          colors: [highlight, color, deepColor],
          stops: const [0.0, 0.56, 1.0],
        ).createShader(const Rect.fromLTWH(0, 0, 1, 1)),
    );

    // 4. Inner translucent pearl-white enamel specular glaze ring
    canvas.save();
    canvas.translate(0.5, 0.5);
    canvas.scale(0.86);
    canvas.translate(-0.5, -0.5);
    canvas.drawPath(
      _medallionPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 / size.width
        ..color = const Color(0xFFFFFFFF).withValues(alpha: isDark ? 0.26 : 0.72),
    );
    canvas.restore();

    // 5. Outer champagne-gold brooch rim
    canvas.drawPath(
      _medallionPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 / size.width
        ..color = rim,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(_FloralMedallionPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.deepColor != deepColor ||
      oldDelegate.rim != rim ||
      oldDelegate.isDark != isDark ||
      oldDelegate.outerRing != outerRing;
}
