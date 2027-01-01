import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/core.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/host/run.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/layout.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/views/profiles/custom/custom.dart';
import 'package:fl_clash/views/profiles/profiles.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:fl_clash/ui/nikki/nikki.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'card.dart';
import 'profile_detail.dart';

typedef _Usage = ({int used, int total, double share});

_Usage? _usageOf(Profile? profile) {
  final info = profile?.subscriptionInfo;
  if (info == null || info.total <= 0) {
    return null;
  }
  final used = info.upload + info.download;
  return (
    used: used,
    total: info.total,
    share: (used / info.total).clamp(0.0, 1.0).toDouble(),
  );
}

DateTime? _expiryOf(Profile? profile) {
  final expire = profile?.subscriptionInfo?.expire ?? 0;
  return expire > 0 ? DateTime.fromMillisecondsSinceEpoch(expire * 1000) : null;
}

int _daysLeft(DateTime expiry) =>
    math.max(0, expiry.difference(DateTime.now()).inDays);

String _expiryText(BuildContext context, DateTime expiry) =>
    context.appLocalizations.profileExpiresIn(expiry.show, _daysLeft(expiry));

void _openProfile(BuildContext context, Profile? profile) {
  switch (profile) {
    case null:
      showProfilesSheet(context);
    case Profile(type: ProfileType.custom, :final id):
      showCustomProfileSheet(context, id);
    case _:
      showProfileDetailSheet(context);
  }
}

const _nearlyUsedShare = 0.9;

String _sourceOf(BuildContext context, ProfileType type) => switch (type) {
  ProfileType.url => context.appLocalizations.remote,
  ProfileType.file => context.appLocalizations.local,
  ProfileType.custom => context.appLocalizations.custom,
};

class ProfilesCard extends ConsumerWidget {
  const ProfilesCard({super.key});

  static const _soonDays = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final density = DashboardDensityScope.of(context);
    final mobile = !density.isDesktop;
    final appLocalizations = context.appLocalizations;
    final profile = ref.watch(currentProfileProvider);
    final switchable = ref.watch(
      profilesProvider.select((profiles) => profiles.length > 1),
    );
    final usage = _usageOf(profile);
    final expiry = _expiryOf(profile);
    final label = DashboardText.label(context);
    final endText = switch ((profile, expiry)) {
      (_, final expiry?) => appLocalizations.profileDaysLeft(_daysLeft(expiry)),
      (final profile?, null) => _sourceOf(context, profile.type),
      _ => null,
    };
    final Widget? end = switch ((endText, expiry)) {
      (final text?, final expiry?) => Tooltip(
        message: _expiryText(context, expiry),
        child: Text(
          text,
          maxLines: 1,
          style: _daysLeft(expiry) <= _soonDays
              ? label.copyWith(color: DashboardColors.of(context).warn)
              : label,
        ),
      ),
      (final text?, null) => Text(text, maxLines: 1, style: label),
      _ => null,
    };
    final sync = profile != null && profile.type == ProfileType.url
        ? _SyncButton(profile: profile)
        : null;
    return DashboardCard(
      semanticLabel: appLocalizations.profile,
      onTap: mobile || profile == null
          ? () => _openProfile(context, profile)
          : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: mobile ? 125 : 0),
        child: mobile && usage != null
            ? _mobileQuota(context, profile, usage, switchable, sync, end)
            : _details(context, profile, usage, switchable, sync, end, endText),
      ),
    );
  }

  Widget _mobileQuota(
    BuildContext context,
    Profile? profile,
    _Usage usage,
    bool switchable,
    Widget? sync,
    Widget? end,
  ) {
    final appLocalizations = context.appLocalizations;
    final label = DashboardText.label(context);
    final traffic = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerEnd,
      child: Text(
        '${dashboardTraffic(usage.used)} / ${dashboardTraffic(usage.total)}',
        maxLines: 1,
        style: label,
      ),
    );
    final percent = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(
        '${usage.share.percentText} ${appLocalizations.usedShort}',
        maxLines: 1,
        style: AppTextStyle.caption1.of(context, emphasized: true).toTabular
            .copyWith(color: NikkiPalette.of(context).inkPrimary),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          spacing: 8,
          children: [
            const NikkiMicroIcon(NikkiAssets.iconProfiles, size: 19),
            Flexible(
              child: Text(
                appLocalizations.profile,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: DashboardText.mobileCardTitle(context),
              ),
            ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: EmojiText(
                  profile?.realLabel ?? appLocalizations.addProfile,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.footnote
                      .of(context, emphasized: true)
                      .copyWith(
                        color: NikkiPalette.of(context).inkPrimary,
                      ),
                ),
              ),
            ),
            if (switchable)
              DashboardIconButton(
                glyph: AppGlyphs.swap,
                tooltip: appLocalizations.switchProfile,
                onPressed: () => showProfilesSheet(context),
              ),
            ?sync,
            GlyphIcon(
              AppGlyphs.chevronForward,
              size: 16,
              color: NikkiPalette.of(context).inkSecondary,
            ),
          ],
        ),
        const SizedBox(height: 6),
        NikkiWavyRibbon(
          value: usage.share,
          height: 24,
          warn: usage.share >= _nearlyUsedShare,
        ),
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 240 && end != null) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DashboardCappedRow(start: percent, end: end),
                  traffic,
                ],
              );
            }
            final summary = Row(
              spacing: 8,
              children: [
                Flexible(child: percent),
                Expanded(flex: 2, child: traffic),
              ],
            );
            return end == null
                ? summary
                : DashboardCappedRow(start: summary, end: end, share: 0.35);
          },
        ),
      ],
    );
  }

  Widget _details(
    BuildContext context,
    Profile? profile,
    _Usage? usage,
    bool switchable,
    Widget? sync,
    Widget? end,
    String? endText,
  ) {
    final appLocalizations = context.appLocalizations;
    final density = DashboardDensityScope.of(context);
    final compact = density.isCompact;
    final mobile = !density.isDesktop;
    final updatedAt = profile?.lastUpdateDate;
    final label = DashboardText.label(context);
    final figure = mobile
        ? AppTextStyle.title3
        : (compact ? AppTextStyle.callout : AppTextStyle.headline);
    final name = mobile || !compact
        ? AppTextStyle.headline
        : AppTextStyle.callout;
    final nameRow = Row(
      children: [
        Flexible(
          child: EmojiText(
            profile?.realLabel ??
                appLocalizations.nullTip(appLocalizations.profile),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: name.of(context, emphasized: true),
          ),
        ),
        if (profile != null && switchable)
          SizedBox(
            height: name.leading,
            child: DashboardIconButton(
              glyph: AppGlyphs.swap,
              tooltip: appLocalizations.switchProfile,
              onPressed: () => showProfilesSheet(context),
            ),
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: mobile ? MainAxisSize.min : MainAxisSize.max,
      children: [
        DashboardCardHeader(
          glyph: AppGlyphs.profiles,
          nikkiIcon: NikkiAssets.iconProfiles,
          title: appLocalizations.profile,
          chevron: mobile,
          trailing: [
            if (mobile)
              ?sync
            else
              Transform.translate(
                offset: const Offset(8, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ?sync,
                    DashboardIconButton(
                      glyph: AppGlyphs.chevronForward,
                      tooltip: appLocalizations.details(
                        appLocalizations.profile,
                      ),
                      onPressed: () => _openProfile(context, profile),
                    ),
                  ],
                ),
              ),
          ],
        ),
        SizedBox(height: mobile ? 12 : 10),
        if (compact && end != null)
          DashboardCappedRow(spacing: _rowGap, start: nameRow, end: end)
        else
          nameRow,
        if (profile != null && !compact)
          LayoutBuilder(
            builder: (context, constraints) {
              final time = updatedAt?.getLastUpdateTimeDesc(context);
              final updated = time == null
                  ? null
                  : appLocalizations.profileUpdatedAt(time);
              final fits =
                  updated == null ||
                  _widthOf(updated, label) +
                          _rowGap +
                          _widthOf(endText ?? '', label) <=
                      constraints.maxWidth;
              return Row(
                spacing: _rowGap,
                children: [
                  Expanded(
                    child: Text(
                      (fits ? updated : time) ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: label,
                    ),
                  ),
                  ?end,
                ],
              );
            },
          ),
        if (mobile) SizedBox(height: profile == null ? 14 : 6) else const Spacer(),
        if (profile == null)
          _AddProfileButton(compact: compact)
        else if (usage != null)
          _UsageMeter(usage: usage, figure: figure, gap: mobile ? 8 : 6)
        else
          _ConfigStats(figure: figure),
      ],
    );
  }
}

const _rowGap = 12.0;

double _widthOf(String text, TextStyle style) =>
    globalState.measure.computeTextSize(Text(text, style: style)).width;


typedef ProfileStats = ({int groups, int proxies, int rules});

ProfileStats profileStatsOf(
  AppliedSummary counts,
  List<ExternalProvider> providers,
) {
  final providedProxies = providers
      .where((provider) => provider.kind == ProviderKind.proxy)
      .fold(0, (sum, provider) => sum + provider.count);
  return (
    groups: counts.groups,
    proxies: counts.proxies + providedProxies,
    rules: counts.rules,
  );
}

class _AddProfileButton extends StatelessWidget {
  const _AddProfileButton({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    // The button fills one level above the surface it stands on.
    return SurfaceScope(
      level: SurfaceLevel.card,
      child: LayoutBuilder(
        builder: (context, constraints) => FittedBox(
          fit: BoxFit.scaleDown,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: TonalButton(
              size: compact ? TonalButtonSize.section : TonalButtonSize.bar,
              glyph: AppGlyphs.addCircle,
              label: context.appLocalizations.addProfile,
              onPressed: () => _openProfile(context, null),
            ),
          ),
        ),
      ),
    );
  }
}

class _SyncButton extends ConsumerWidget {
  const _SyncButton({required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUpdating = ref.watch(isUpdatingProvider(profile.updatingKey));
    if (isUpdating) {
      return const SizedBox.square(
        dimension: 32,
        child: Center(child: ActivityIndicator(size: 18)),
      );
    }
    return DashboardIconButton(
      glyph: AppGlyphs.sync,
      tooltip: context.appLocalizations.update,
      onPressed: () => syncProfile(ref, profile),
    );
  }
}

class _ConfigStats extends ConsumerWidget {
  const _ConfigStats({required this.figure});

  final AppTextStyle figure;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final configCounts = ref.watch(
      runStateProvider.select((run) => run.applied.counts),
    );
    final providers = ref.watch(providersProvider);
    final appLocalizations = context.appLocalizations;
    final stats = switch (configCounts) {
      final counts? => profileStatsOf(counts, providers),
      null => null,
    };
    final figure = DashboardText.figure(
      context,
      this.figure,
    ).copyWith(letterSpacing: 0);
    final label = DashboardText.label(context);
    Widget item(
      int? value,
      String name, [
      CrossAxisAlignment alignment = CrossAxisAlignment.center,
    ]) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          value == null ? '—' : dashboardCount(value),
          maxLines: 1,
          style: figure,
        ),
        Text(name, maxLines: 1, style: label),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: constraints.maxWidth),
          child: IntrinsicWidth(
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: item(
                      stats?.groups,
                      appLocalizations.proxyGroupsShort,
                      CrossAxisAlignment.start,
                    ),
                  ),
                ),
                item(stats?.proxies, appLocalizations.proxies),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: item(
                      stats?.rules,
                      appLocalizations.rules,
                      CrossAxisAlignment.end,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UsageMeter extends StatelessWidget {
  const _UsageMeter({
    required this.usage,
    required this.figure,
    required this.gap,
  });

  final _Usage usage;
  final AppTextStyle figure;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final percent = DashboardText.figure(
              context,
              figure,
            ).copyWith(letterSpacing: 0);
            final unit = DashboardText.unit(context, AppTextStyle.footnote);
            final used = ' ${context.appLocalizations.usedShort}';
            final traffic =
                '${dashboardTraffic(usage.used)} / ${dashboardTraffic(usage.total)}';
            final trafficStyle = AppTextStyle.footnote
                .of(context)
                .toTabular
                .copyWith(color: context.colorScheme.onSurfaceVariant);
            final showUnit =
                _widthOf(usage.share.percentText, percent) +
                    _widthOf(used, unit) +
                    _rowGap +
                    _widthOf(traffic, trafficStyle) <=
                constraints.maxWidth;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              spacing: _rowGap,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: usage.share.percentText, style: percent),
                      if (showUnit) TextSpan(text: used, style: unit),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    traffic,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: trafficStyle,
                  ),
                ),
              ],
            );
          },
        ),
        SizedBox(height: gap),
        SizedBox(
          height: 12,
          child: CustomPaint(
            painter: _WavyProgressPainter(
              value: usage.share,
              active: usage.share >= _nearlyUsedShare
                  ? DashboardColors.of(context).warn
                  : NikkiPalette.of(context).rose,
              activeEnd: usage.share >= _nearlyUsedShare
                  ? DashboardColors.of(context).warn
                  : NikkiPalette.of(context).champagne,
              track: DashboardColors.of(context).tone2,
            ),
          ),
        ),
      ],
    );
  }
}

/// The M3 Expressive wavy linear indicator: a wave up to [value], a gap,
/// then a flat track ending in a stop dot.
class _WavyProgressPainter extends CustomPainter {
  const _WavyProgressPainter({
    required this.value,
    required this.active,
    required this.activeEnd,
    required this.track,
  });

  static const _stroke = 4.0;
  static const _amplitude = 3.0;
  static const _wavelength = 12.0;
  static const _gap = 6.0;
  static const _stop = 4.0;

  final double value;
  final Color active;
  final Color activeEnd;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final mid = size.height / 2;
    const start = _stroke / 2;
    final end = size.width - _stroke / 2;
    final split = start + (end - start) * value;
    final paint = Paint()
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    if (value > 0) {
      final wave = Path()..moveTo(start, mid);
      for (var x = start; x <= split; x += 1) {
        wave.lineTo(
          x,
          mid + _amplitude * math.sin((x - start) / _wavelength * 2 * math.pi),
        );
      }
      final wavePaint = Paint()
        ..strokeWidth = _stroke
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..shader = LinearGradient(
          colors: [active, activeEnd],
        ).createShader(Rect.fromLTRB(start, 0, math.max(split, start + 1), size.height));
      canvas.drawPath(wave, wavePaint);
    }
    final trackStart = value > 0 ? split + _gap + _stroke : start;
    if (trackStart < end - _stop) {
      canvas.drawLine(
        Offset(trackStart, mid),
        Offset(end - _stop - _gap, mid),
        paint..color = track,
      );
    }
    if (value < 1) {
      canvas.drawCircle(
        Offset(end - _stop / 2, mid),
        _stop / 2,
        Paint()..color = activeEnd,
      );
    }
  }

  @override
  bool shouldRepaint(_WavyProgressPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.active != active ||
      oldDelegate.activeEnd != activeEnd ||
      oldDelegate.track != track;
}
