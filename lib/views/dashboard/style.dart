import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:flutter/widgets.dart';

class DashboardColors {
  const DashboardColors._({
    required this.page,
    required this.card,
    required this.tone,
    required this.tone2,
    required this.track,
    required this.thumb,
    required this.series2,
    required this.ok,
    required this.okContainer,
    required this.onOkContainer,
    required this.warn,
    required this.warnContainer,
    required this.onWarnContainer,
  });

  factory DashboardColors.of(BuildContext context) {
    final colorScheme = context.colorScheme;
    final palette = NikkiPalette.of(context);
    return DashboardColors._(
      page: SurfaceLevel.page.colorOf(colorScheme),
      card: palette.cardFill,
      tone: palette.tone,
      tone2: palette.tone2,
      track: colorScheme.surfaceContainerHighest,
      thumb: palette.champagne,
      series2: palette.uploadChart,
      ok: palette.mint,
      okContainer: palette.mintContainer,
      onOkContainer: palette.onMintContainer,
      warn: palette.coral,
      warnContainer: palette.coralContainer,
      onWarnContainer: palette.onCoralContainer,
    );
  }

  final Color page;
  final Color card;

  final Color tone;

  final Color tone2;
  final Color track;
  final Color thumb;
  final Color series2;
  final Color ok;
  final Color okContainer;
  final Color onOkContainer;
  final Color warn;
  final Color warnContainer;
  final Color onWarnContainer;
}

/// Values are the design's CSS shadows. A CSS blur is twice its sigma while
/// Flutter turns a blur radius r into a sigma of 0.577 r + 0.5, so each one
/// goes through [_blur] or it renders a third heavier.
abstract final class DashboardShadows {
  static List<BoxShadow> e1(BuildContext context) =>
      NikkiPalette.of(context).cardShadows;

  static List<BoxShadow> e2(BuildContext context) =>
      context.colorScheme.brightness == Brightness.dark ? _e2Dark : _e2Light;

  static BoxShadow _shadow(
    int alpha,
    double y,
    double cssBlur, [
    double spread = 0,
  ]) => BoxShadow(
    color: Color.fromARGB(alpha, 0, 0, 0),
    offset: Offset(0, y),
    blurRadius: _blur(cssBlur),
    spreadRadius: spread,
  );

  static double _blur(double cssBlur) =>
      cssBlur <= 1 ? 0 : (cssBlur / 2 - 0.5) / 0.57735;

  static final _e2Light = [
    _shadow(0x0F, 1, 3),
    _shadow(0x14, 10, 24),
    _shadow(0x38, 32, 64, -12),
  ];

  static final _e2Dark = [_shadow(0x80, 2, 6), _shadow(0xB3, 32, 64, -12)];
}

/// Off the [AppCorner] scale: a dashboard card is taller than any other
/// surface in the app and keeps a larger corner than a sheet.
abstract final class DashboardCorner {
  static const desktopCard = 32.0;
  static const mobileCard = 34.0;
  static const block = 20.0;
  static const mobileBlock = 22.0;
  static const tab = 16.0;
  static const tableHeader = 12.0;
  static const badge = 14.0;
}

final _groupedFormat = NumberFormat.decimalPattern('en');

/// Grouped digits, as the design shows them, until they outgrow a third of a
/// phone's width.
String dashboardCount(int count) =>
    count < 100000 ? _groupedFormat.format(count) : count.compact;

String dashboardTraffic(num bytes) {
  final show = bytes.traffic;
  return '${show.value} ${show.unit}';
}

/// The dashboard's text roles; every figure reads in tabular digits.
abstract final class DashboardText {
  static TextStyle cardTitle(BuildContext context) => AppTextStyle.footnote
      .of(context, emphasized: true)
      .copyWith(color: NikkiPalette.of(context).inkSecondary);

  static TextStyle mobileCardTitle(BuildContext context) => AppTextStyle
      .subheadline
      .of(context, emphasized: true)
      .copyWith(color: NikkiPalette.of(context).inkPrimary);

  static TextStyle label(BuildContext context, {Color? color}) => AppTextStyle
      .caption1
      .of(context)
      .toTabular
      .copyWith(color: color ?? NikkiPalette.of(context).inkSecondary);

  static TextStyle figure(
    BuildContext context,
    AppTextStyle style, {
    Color? color,
  }) => style
      .of(context, emphasized: true)
      .toTabular
      .copyWith(
        color: color ?? NikkiPalette.of(context).inkPrimary,
        letterSpacing: -0.02 * style.size,
      );

  static TextStyle unit(
    BuildContext context, [
    AppTextStyle style = AppTextStyle.subheadline,
  ]) => style
      .of(context, emphasized: true)
      .copyWith(color: NikkiPalette.of(context).inkSecondary);

  static TextStyle rowTitle(BuildContext context) => AppTextStyle.subheadline
      .of(context, emphasized: true)
      .copyWith(color: NikkiPalette.of(context).inkPrimary);
}
