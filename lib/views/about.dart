import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/host/app_update.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status.dart';
import 'package:fl_clash/views/dashboard/widgets/live_status_builtin.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:fl_clash/ui/nikki/nikki.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AboutView extends ConsumerWidget {
  static const _tileVerticalPadding = 11.0;

  const AboutView({super.key});

  Future<void> _checkUpdate(BuildContext context, WidgetRef ref) async {
    final outcome = await ref
        .read(updateActionProvider.notifier)
        .checkUpdate(user: true);
    if (outcome == UpdateCheckOutcome.downloading && context.mounted) {
      showLiveStatus(context, watchUpdateStatuses);
    }
  }

  Widget _buildLinkItem({
    required Widget leading,
    required String title,
    required String url,
    required String label,
  }) {
    return ListItem(
      leading: leading,
      title: Text(title),
      subtitle: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: const GlyphIcon(AppGlyphs.openExternal),
      onTap: () {
        dialogs.openUrl(url);
      },
    );
  }

  Widget _buildUpdateSection(
    BuildContext context,
    Widget Function(Glyph) buildLeading,
    double? minVerticalPadding,
  ) {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      title: appLocalizations.update,
      items: [
        ConfigToggleItem(
          leading: buildLeading(AppGlyphs.autoCheckUpdate),
          minVerticalPadding: minVerticalPadding,
          title: (l) => l.autoCheckUpdate,
          selector: appSettingProvider.select((state) => state.autoCheckUpdate),
          onChanged: (ref, value) => ref
              .read(appSettingProvider.notifier)
              .update((state) => state.copyWith(autoCheckUpdate: value)),
        ),
        ConfigOptionsItem<UpdateChannel>(
          leading: buildLeading(AppGlyphs.updateChannel),
          minVerticalPadding: minVerticalPadding,
          title: (l) => l.updateChannel,
          options: UpdateChannel.values,
          textBuilder: (channel) => channel.label,
          selector: appSettingProvider.select((state) => state.updateChannel),
          onChanged: (ref, value) => ref
              .read(appSettingProvider.notifier)
              .update((state) => state.copyWith(updateChannel: value)),
        ),
      ],
    );
  }

  Widget _buildMoreSection(
    BuildContext context,
    Widget Function(Glyph) buildLeading,
  ) {
    final appLocalizations = context.appLocalizations;
    return generateSection(
      title: appLocalizations.more,
      items: [
        _buildLinkItem(
          leading: buildLeading(AppGlyphs.code),
          title: appLocalizations.project,
          url: 'https://github.com/$repository',
          label: 'github.com/$repository',
        ),
        _buildLinkItem(
          leading: buildLeading(AppGlyphs.cpu),
          title: appLocalizations.core,
          url: 'https://github.com/concord-net/concord',
          label: 'github.com/concord-net/concord',
        ),
        _buildLinkItem(
          leading: buildLeading(AppGlyphs.layers),
          title: appLocalizations.ui,
          url: 'https://github.com/chen08209/prism_ui',
          label: 'github.com/chen08209/prism_ui',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appLocalizations = context.appLocalizations;
    final isLoading = ref.watch(
      appUpdateStateProvider.select((state) => state is AppUpdateStateChecking),
    );
    final filledPrefixIcons = ListLeadingStyle.maybeOf(context)?.toneOf != null;

    Widget buildLeading(Glyph glyph) {
      if (filledPrefixIcons) return GlyphIcon(glyph);
      return Builder(
        builder: (context) {
          final colorScheme = context.colorScheme;
          return DecoratedBox(
            decoration: ShapeDecoration(
              color: context.raisedSurfaceLevel.colorOf(colorScheme),
              shape: AppShape.md,
            ),
            child: SizedBox.square(
              dimension: 40,
              child: Center(
                child: GlyphIcon(
                  glyph,
                  size: 20,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        },
      );
    }

    final selfUpdate = ref
        .watch(hostFeaturesProvider)
        .contains(HostFeature.selfUpdate);
    return Scaffold(
      isLoading: isLoading,
      title: appLocalizations.about,
      body: ListView(
        padding: context.listInsets.page().copyWith(
          top: context.contentTopPadding,
          bottom: 32 + context.bottomInset,
        ),
        children: [
          _AboutHero(
            onCheckUpdate: selfUpdate ? () => _checkUpdate(context, ref) : null,
            onEnterDeveloperMode: () {
              ref
                  .read(appSettingProvider.notifier)
                  .update((state) => state.copyWith(developerMode: true));
              dialogs.showBanner(
                appLocalizations.developerModeEnableTip,
                level: BannerLevel.success,
              );
            },
          ),
          if (selfUpdate) ...[
            const SizedBox(height: 8),
            _buildUpdateSection(
              context,
              buildLeading,
              filledPrefixIcons ? null : _tileVerticalPadding,
            ),
          ],
          _buildMoreSection(context, buildLeading),
        ],
      ),
    );
  }
}

class _AboutHero extends StatelessWidget {
  final VoidCallback? onCheckUpdate;
  final VoidCallback onEnterDeveloperMode;

  const _AboutHero({
    required this.onCheckUpdate,
    required this.onEnterDeveloperMode,
  });

  static const _logoSize = 104.0;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final palette = NikkiPalette.of(context);
    final appLocalizations = context.appLocalizations;
    return Padding(
      padding: context.listInsets.page(top: infoSectionSpacing),
      child: Column(
        children: [
          _DeveloperModeDetector(
            onEnterDeveloperMode: onEnterDeveloperMode,
            child: Container(
              width: _logoSize,
              height: _logoSize,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: palette.rimGradient,
                boxShadow: [
                  BoxShadow(
                    color: palette.rose.withValues(
                      alpha: palette.isDark ? 0.34 : 0.24,
                    ),
                    blurRadius: 18,
                    spreadRadius: -2,
                    offset: const Offset(0, 6),
                  ),
                  BoxShadow(
                    color: palette.champagne.withValues(
                      alpha: palette.isDark ? 0.24 : 0.22,
                    ),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.isDark
                      ? const Color(0xFF281C3E)
                      : const Color(0xFFFFFBFE),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/icon.png',
                    width: _logoSize - 8,
                    height: _logoSize - 8,
                    fit: BoxFit.cover,
                    cacheWidth: 320,
                    filterQuality: FilterQuality.high,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            appName,
            style: AppTextStyle.title2.of(context, emphasized: true),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _Pill(
                label: installedVersionLabel(globalState.packageInfo.version),
                color: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
              ),
              _Pill(
                label: 'GPL-3.0',
                color: context.raisedSurfaceLevel.colorOf(colorScheme),
                foregroundColor: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Text(
              appLocalizations.desc,
              textAlign: TextAlign.center,
              style: AppTextStyle.subheadline
                  .of(context)
                  .copyWith(color: colorScheme.onSurfaceVariant, height: 1.5),
            ),
          ),
          if (onCheckUpdate != null) ...[
            const SizedBox(height: 20),
            TonalButton(
              size: TonalButtonSize.bar,
              glyph: AppGlyphs.sync,
              label: appLocalizations.checkUpdate,
              onPressed: onCheckUpdate,
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final Color foregroundColor;

  const _Pill({
    required this.label,
    required this.color,
    required this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(color: color, shape: AppShape.full),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          style: AppTextStyle.caption1
              .of(context, emphasized: true)
              .copyWith(color: foregroundColor),
        ),
      ),
    );
  }
}

class _DeveloperModeDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback onEnterDeveloperMode;

  const _DeveloperModeDetector({
    required this.child,
    required this.onEnterDeveloperMode,
  });

  @override
  State<_DeveloperModeDetector> createState() => _DeveloperModeDetectorState();
}

class _DeveloperModeDetectorState extends State<_DeveloperModeDetector> {
  int _counter = 0;
  Timer? _timer;

  void _handleTap() {
    _counter++;
    if (_counter >= 5) {
      widget.onEnterDeveloperMode();
      _resetCounter();
    } else {
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 1), _resetCounter);
    }
  }

  void _resetCounter() {
    _counter = 0;
    _timer?.cancel();
    _timer = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: _handleTap, child: widget.child);
  }
}
