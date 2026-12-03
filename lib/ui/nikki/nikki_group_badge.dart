import 'dart:math' as math;

import 'package:fl_clash/enum/enum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'nikki_assets.dart';
import 'nikki_palette.dart';

typedef _MedallionStyle = ({
  String asset,
  Color lightBg,
  Color lightInk,
  Color darkBg,
  Color darkInk,
});

/// Two-layer Miraland floral medallion system for proxy groups:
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
      lightBg: Color(0xFFFDE5EE),
      lightInk: Color(0xFFC8507D),
      darkBg: Color(0xFF4B2541),
      darkInk: Color(0xFFFFA8CA),
    ),
    'mediaCn': (
      asset: NikkiAssets.groupMediaCn,
      lightBg: Color(0xFFFEECE2),
      lightInk: Color(0xFFC76B45),
      darkBg: Color(0xFF4A2B2D),
      darkInk: Color(0xFFFFBE9E),
    ),
    'ai': (
      asset: NikkiAssets.groupAi,
      lightBg: Color(0xFFFCF1DA),
      lightInk: Color(0xFFB58034),
      darkBg: Color(0xFF473728),
      darkInk: Color(0xFFF6D996),
    ),
    'telegram': (
      asset: NikkiAssets.groupTelegram,
      lightBg: Color(0xFFE6EEFD),
      lightInk: Color(0xFF5375BD),
      darkBg: Color(0xFF273459),
      darkInk: Color(0xFFA5C7FF),
    ),
    'apple': (
      asset: NikkiAssets.groupApple,
      lightBg: Color(0xFFF6ECF5),
      lightInk: Color(0xFF8B6287),
      darkBg: Color(0xFF3E2D4C),
      darkInk: Color(0xFFE7C7EC),
    ),
    'adblock': (
      asset: NikkiAssets.groupAdblock,
      lightBg: Color(0xFFF3E6FA),
      lightInk: Color(0xFF885AB8),
      darkBg: Color(0xFF3D2856),
      darkInk: Color(0xFFD6B4FF),
    ),
    'reject': (
      asset: NikkiAssets.groupReject,
      lightBg: Color(0xFFFCE4E9),
      lightInk: Color(0xFFBF4C63),
      darkBg: Color(0xFF4C2335),
      darkInk: Color(0xFFFFA5B4),
    ),
    'direct': (
      asset: NikkiAssets.groupDirect,
      lightBg: Color(0xFFE0F5F2),
      lightInk: Color(0xFF2F8F84),
      darkBg: Color(0xFF1F3E42),
      darkInk: Color(0xFF93E8DE),
    ),
    'domestic': (
      asset: NikkiAssets.groupDomestic,
      lightBg: Color(0xFFE2F5EB),
      lightInk: Color(0xFF338C6B),
      darkBg: Color(0xFF203E38),
      darkInk: Color(0xFF9BEAC8),
    ),
    'fallback': (
      asset: NikkiAssets.groupFallback,
      lightBg: Color(0xFFE5F4E8),
      lightInk: Color(0xFF488B5D),
      darkBg: Color(0xFF253F35),
      darkInk: Color(0xFFA6E8B8),
    ),
    'auto': (
      asset: NikkiAssets.groupAuto,
      lightBg: Color(0xFFFEF3D8),
      lightInk: Color(0xFFBD872E),
      darkBg: Color(0xFF4A3A26),
      darkInk: Color(0xFFF8DD99),
    ),
    'other': (
      asset: NikkiAssets.groupOther,
      lightBg: Color(0xFFEEE8FC),
      lightInk: Color(0xFF745CB5),
      darkBg: Color(0xFF342958),
      darkInk: Color(0xFFCBB9FF),
    ),
    'international': (
      asset: NikkiAssets.groupInternational,
      lightBg: Color(0xFFFCE5F0),
      lightInk: Color(0xFFCE5686),
      darkBg: Color(0xFF4A2546),
      darkInk: Color(0xFFFCA7CD),
    ),
  };

  static const _genericPalette = <({
    Color lightBg,
    Color lightInk,
    Color darkBg,
    Color darkInk,
  })>[
    // 0. Sakura Rose
    (
      lightBg: Color(0xFFFCE6F0),
      lightInk: Color(0xFFCC5887),
      darkBg: Color(0xFF4A2644),
      darkInk: Color(0xFFFCA7CD),
    ),
    // 1. Dreamy Lilac
    (
      lightBg: Color(0xFFEEE8FC),
      lightInk: Color(0xFF7B5FB8),
      darkBg: Color(0xFF362A59),
      darkInk: Color(0xFFD0BEFF),
    ),
    // 2. Mint Jade
    (
      lightBg: Color(0xFFE2F5ED),
      lightInk: Color(0xFF348D6D),
      darkBg: Color(0xFF203F3A),
      darkInk: Color(0xFF9BEBC9),
    ),
    // 3. Champagne Gold
    (
      lightBg: Color(0xFFFCF1DA),
      lightInk: Color(0xFFB78234),
      darkBg: Color(0xFF483827),
      darkInk: Color(0xFFF6DB98),
    ),
    // 4. Periwinkle Sky
    (
      lightBg: Color(0xFFE6EEFD),
      lightInk: Color(0xFF5375BD),
      darkBg: Color(0xFF28345A),
      darkInk: Color(0xFFA7C8FF),
    ),
    // 5. Peach Blossom
    (
      lightBg: Color(0xFFFEECE2),
      lightInk: Color(0xFFC56D49),
      darkBg: Color(0xFF4A2C2F),
      darkInk: Color(0xFFFFC1A3),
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

    // Order matters: specific streaming / services before broad domestic/intl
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

    // Layer 2: Unknown airport/brand group -> rotate across 6 pastel medallions
    final slot = (indexHint ?? _stableHash(rawName)) % _genericPalette.length;
    final swatch = _genericPalette[slot];
    final icon = NikkiAssets.genericGroupIcons[slot];
    return (
      asset: icon,
      lightBg: swatch.lightBg,
      lightInk: swatch.lightInk,
      darkBg: swatch.darkBg,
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
    final ink = palette.isDark ? style.darkInk : style.lightInk;

    final svg = SvgPicture.asset(
      style.asset,
      width: size * (plain ? 0.72 : 0.56),
      height: size * (plain ? 0.72 : 0.56),
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
    );

    if (plain) {
      return SizedBox.square(dimension: size, child: Center(child: svg));
    }

    final badge = CustomPaint(
      painter: _FloralMedallionPainter(
        color: bg,
        rim: palette.isDark
            ? palette.champagne.withValues(alpha: 0.34)
            : palette.champagne.withValues(alpha: 0.48),
        outerRing: ring,
      ),
      child: SizedBox.square(dimension: size, child: Center(child: svg)),
    );
    return badge;
  }
}

/// Smooth 8-petal Miraland floral medallion normalized inside the 0..1 square.
Path _buildFloralMedallionPath() {
  const petals = 8;
  const samples = 96;
  const cx = 0.5;
  const cy = 0.5;
  const baseRadius = 0.435;
  const petalAmplitude = 0.048;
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
    required this.rim,
    this.outerRing,
  });

  final Color color;
  final Color rim;
  final Color? outerRing;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width, size.height);
    if (outerRing case final ringColor?) {
      canvas.drawPath(
        _medallionPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0 / size.width
          ..color = ringColor,
      );
    }
    canvas
      ..drawPath(_medallionPath, Paint()..color = color)
      ..drawPath(
        _medallionPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0 / size.width
          ..color = rim,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FloralMedallionPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.rim != rim ||
      oldDelegate.outerRing != outerRing;
}
