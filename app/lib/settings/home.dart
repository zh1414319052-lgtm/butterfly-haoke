import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:butterfly/api/device_memory.dart';
import 'package:butterfly/actions/shortcuts.dart';
import 'package:butterfly/api/connection_icon.dart';
import 'package:butterfly/api/file_system.dart';
import 'package:butterfly/api/open.dart';
import 'package:butterfly/api/system_information.dart';
import 'package:butterfly/dialogs/bug_report.dart';
import 'package:butterfly/cubits/settings.dart';
import 'package:butterfly/dialogs/input.dart';
import 'package:butterfly/dialogs/collaboration/options.dart';
import 'package:butterfly/helpers/app_locale.dart';
import 'package:butterfly/helpers/immersive_mode.dart';
import 'package:butterfly/main.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:butterfly/services/document_state.dart';
import 'package:butterfly/services/logger.dart';
import 'package:butterfly/settings/data.dart';
import 'package:butterfly/settings/display_calibration.dart';
import 'package:butterfly/settings/backup.dart';
import 'package:butterfly/settings/connection.dart';
import 'package:butterfly/theme.dart';
import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:butterfly/visualizer/connection.dart';
import 'package:butterfly/widgets/connection_icon_field.dart';
import 'package:butterfly/widgets/updates/haoke_update_dialog.dart';
import 'package:lw_sysapi/lw_sysapi.dart' show SystemFileDialogs;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:flutter_localized_locales/flutter_localized_locales.dart';
import 'package:go_router/go_router.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:intl/intl.dart' show DateFormat;
import 'package:keybinder/keybinder.dart';
import 'package:lw_file_system/lw_file_system.dart';
import 'package:material_leap/material_leap.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:settings_leap/settings_leap.dart';
import 'package:talker_flutter/talker_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;

part 'pages/behaviors/home.dart';
part 'pages/behaviors/persistence.dart';
part 'pages/connections.dart';
part 'pages/data.dart';
part 'pages/experiments.dart';
part 'pages/general.dart';
part 'pages/inputs.dart';
part 'pages/logs.dart';
part 'pages/personalization.dart';
part 'pages/view.dart';

final settingsTree = SettingsLeapTree<ButterflySettings>({
  'general': _generalSettingsPage,
  'data': _dataSettingsPage,
  'behaviors': _behaviorsSettingsPage,
  'inputs': _inputsSettingsPage,
  'personalization': _personalizationSettingsPage,
  'view': _viewSettingsPage,
  'connections': _connectionsSettingsPage,
  'experiments': _experimentsSettingsPage,
  'logs': _logsSettingsPage,
}, appBarBuilder: settingsLeapWindowAppBar<SettingsCubit, ButterflySettings>);

void _resetSettingsPage(
  BuildContext context,
  ButterflySettings Function(
    ButterflySettings current,
    ButterflySettings defaults,
  )
  reset,
) {
  context.read<SettingsCubit>().resetSettings(reset);
}

void openSettingsPage(BuildContext context, String id) {
  if (!SettingsLeapDialogNavigator.maybePush(
    context,
    SettingsDetailsPage(id: id, inView: true),
  )) {
    context.push('/settings/${settingsLeapPagePath(id)}');
  }
}

void openConnectionSettings(BuildContext context, String remote) {
  if (!SettingsLeapDialogNavigator.maybePush(
    context,
    ConnectionSettingsPage(remote: remote, inView: true),
  )) {
    context.pushNamed('connection', pathParameters: {'id': remote});
  }
}

class SettingsPage extends StatefulWidget {
  final bool inView;
  const SettingsPage({super.key, this.inView = false});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _mobileQuery = '';

  Widget _buildMobileGroupedSettings(
    BuildContext context,
    HaokeAtelierPalette palette,
    double bottomSafeInset,
  ) {
    final loc = AppLocalizations.of(context);
    final q = _mobileQuery.trim().toLowerCase();

    final group1 = <(String, Color, Color, PhosphorIconData)>[
      ('general', palette.accentChipBg, palette.accentText, PhosphorIconsFill.gear),
      ('personalization', palette.sageSoft, palette.sageText, PhosphorIconsFill.palette),
      ('data', const Color(0xFFE0E7FF), const Color(0xFF4338CA), PhosphorIconsFill.database),
    ];
    final group2 = <(String, Color, Color, PhosphorIconData)>[
      ('inputs', const Color(0xFFFCE7F3), const Color(0xFFBE185D), PhosphorIconsFill.pencilSimple),
      ('behaviors', palette.accentSoft, palette.accentText, PhosphorIconsFill.sliders),
      ('view', palette.sageSoft, palette.sageText, PhosphorIconsFill.eye),
      ('connections', const Color(0xFFE0F2FE), const Color(0xFF0369A1), PhosphorIconsFill.cloud),
      ('experiments', const Color(0xFFF3E8FF), const Color(0xFF7E22CE), PhosphorIconsFill.flask),
      ('logs', palette.controlSurface, palette.inkSecondary, PhosphorIconsFill.bug),
    ];

    List<(String, String, Color, Color, PhosphorIconData)> resolveGroup(
      List<(String, Color, Color, PhosphorIconData)> items,
    ) {
      final out = <(String, String, Color, Color, PhosphorIconData)>[];
      for (final item in items) {
        final page = settingsTree.pageById(item.$1);
        if (page == null) continue;
        final label = page.displayName(context);
        if (q.isNotEmpty &&
            !label.toLowerCase().contains(q) &&
            !item.$1.toLowerCase().contains(q)) {
          continue;
        }
        out.add((item.$1, label, item.$2, item.$3, item.$4));
      }
      return out;
    }

    final g1 = resolveGroup(group1);
    final g2 = resolveGroup(group2);

    Widget buildCardGroup(
      List<(String, String, Color, Color, PhosphorIconData)> items,
    ) {
      if (items.isEmpty) return const SizedBox.shrink();
      final isDark = palette.brightness == Brightness.dark;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: palette.cardSurface,
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          border: Border.all(color: palette.cardRim, width: 1),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.all(Radius.circular(18)),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    indent: 60,
                    color: palette.hairline,
                  ),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => context.go(
                      '/settings/${settingsLeapPagePath(items[i].$1)}',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? items[i].$4.withValues(alpha: 0.20)
                                  : items[i].$3,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(11),
                              ),
                            ),
                            child: Center(
                              child: PhosphorIcon(
                                items[i].$5,
                                size: 18,
                                color: isDark
                                    ? Color.lerp(items[i].$4, Colors.white, 0.35)
                                    : items[i].$4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              items[i].$2,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: palette.ink,
                              ),
                            ),
                          ),
                          PhosphorIcon(
                            PhosphorIconsLight.caretRight,
                            size: 16,
                            color: palette.inkMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomSafeInset + 104),
      children: [
        const _HaokeEditionHighlightBanner(),
        const SizedBox(height: 12),
        SearchBar(
          constraints: const BoxConstraints(minHeight: 42, maxHeight: 44),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 14),
          ),
          hintText: loc.search,
          leading: PhosphorIcon(
            PhosphorIconsLight.magnifyingGlass,
            size: 17,
            color: palette.inkMuted,
          ),
          onChanged: (value) => setState(() => _mobileQuery = value),
        ),
        const SizedBox(height: 12),
        buildCardGroup(g1),
        if (g1.isNotEmpty && g2.isNotEmpty) const SizedBox(height: 12),
        buildCardGroup(g2),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = BlocBuilder<SettingsCubit, ButterflySettings>(
      builder: (context, state) => SettingsLeapView<ButterflySettings>(
        tree: settingsTree,
        state: state,
        title: (context) => AppLocalizations.of(context).settings,
        searchHint: (context) => AppLocalizations.of(context).search,
        isDialog: widget.inView,
        onOpenPage: widget.inView
            ? null
            : (context, id, page, focusedId) {
                context.go(
                  '/settings/${settingsLeapPagePath(id)}',
                  extra: focusedId,
                );
              },
      ),
    );

    if (widget.inView) return child;

    final palette = HaokeAtelierPalette.of(context);
    final isMobile =
        MediaQuery.sizeOf(context).shortestSide < LeapBreakpoints.compact;
    final bottomSafeInset = MediaQuery.paddingOf(context).bottom;

    return HaokeAtelierBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: isMobile
            ? null
            : WindowTitleBar<SettingsCubit, ButterflySettings>(
                title: Text(AppLocalizations.of(context).settings),
                inView: widget.inView,
              ),
        body: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                      child: Text(
                        AppLocalizations.of(context).settings,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _buildMobileGroupedSettings(
                      context,
                      palette,
                      bottomSafeInset,
                    ),
                  ),
                ],
              )
            : child,
      ),
    );
  }
}

class _HaokeEditionHighlightBanner extends StatefulWidget {
  const _HaokeEditionHighlightBanner();

  @override
  State<_HaokeEditionHighlightBanner> createState() =>
      _HaokeEditionHighlightBannerState();
}

class _HaokeEditionHighlightBannerState
    extends State<_HaokeEditionHighlightBanner> {
  late final Future<String> _versionFuture;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _versionFuture = getCurrentVersion();
  }

  Future<void> _onCheckUpdates() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await runManualHaokeUpdateCheck(context);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    final loc = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.brightness == Brightness.dark
              ? const [Color(0xFF282218), Color(0xFF201D18)]
              : const [Color(0xFFFFF8EB), Color(0xFFFFFDF9)],
        ),
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.28),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(12)),
              child: Image.asset(
                logoAsset,
                width: 38,
                height: 38,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    loc.haokeCommunityTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FutureBuilder<String>(
                    future: _versionFuture,
                    builder: (context, snap) {
                      final v = snap.data ?? '';
                      final sub = v.isEmpty
                          ? loc.haokeCommunitySubtitle
                          : 'v$v · AGPL-3.0';
                      return Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.8,
                          color: palette.inkMuted,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: palette.primaryGradient,
                borderRadius: const BorderRadius.all(Radius.circular(99)),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: const BorderRadius.all(Radius.circular(99)),
                child: InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(99)),
                  onTap: _checking ? null : _onCheckUpdates,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: _checking
                        ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            loc.update,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: palette.brightness == Brightness.dark
                                  ? const Color(0xFF1F160A)
                                  : Colors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsDetailsPage extends StatelessWidget {
  final String id;
  final String? focusedId;
  final bool inView;

  const SettingsDetailsPage({
    super.key,
    required this.id,
    this.focusedId,
    this.inView = false,
  });

  @override
  Widget build(BuildContext context) {
    final page =
        settingsTree.pageById(id) ??
        settingsTree.pageIds
            .where((key) => key.endsWith('.$id'))
            .map(settingsTree.pageById)
            .firstOrNull;
    if (page == null) {
      return HaokeAtelierBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: inView
              ? AppBar(title: Text(AppLocalizations.of(context).settings))
              : WindowTitleBar<SettingsCubit, ButterflySettings>(
                  title: Text(AppLocalizations.of(context).settings),
                ),
          body: Center(child: Text(AppLocalizations.of(context).error)),
        ),
      );
    }
    final generated = BlocBuilder<SettingsCubit, ButterflySettings>(
      builder: (context, state) => SettingsLeapGeneratedPage<ButterflySettings>(
        page: page,
        pageId: id,
        appBarBuilder: settingsTree.appBarBuilder,
        focusedId: focusedId,
        state: state,
        inView: inView,
        cardMargin: settingsCardMargin,
        cardPadding: settingsCardPadding,
        sectionTitlePadding: settingsCardTitlePadding,
      ),
    );
    if (inView) return generated;
    return HaokeAtelierBackdrop(child: generated);
  }
}
