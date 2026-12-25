import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:butterfly/actions/new.dart';
import 'package:butterfly/actions/settings.dart';
import 'package:butterfly/api/file_system.dart';
import 'package:butterfly/api/open.dart';
import 'package:butterfly/cubits/settings.dart';
import 'package:butterfly/dialogs/template.dart';
import 'package:butterfly/helpers/app_locale.dart';
import 'package:butterfly/models/defaults.dart';
import 'package:butterfly/settings/data.dart';
import 'package:butterfly/settings/home.dart';
import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:butterfly/views/files/card.dart';
import 'package:butterfly/views/files/recent.dart';
import 'package:butterfly/widgets/updates/haoke_update_gate.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:lw_file_system/lw_file_system.dart';
import 'package:material_leap/material_leap.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../main.dart';
import '../files/view.dart';

part 'start.dart';
part 'header.dart';

class HomePage extends StatefulWidget {
  final AssetLocation? selectedAsset;

  const HomePage({super.key, this.selectedAsset});

  @override
  State<HomePage> createState() => _HomePageState();
}

enum _MobileTab { home, files, settings }

class _HomePageState extends State<HomePage> {
  final GlobalKey<FilesViewState> _filesViewKey = GlobalKey();
  final GlobalKey<RecentFilesViewState> _recentFilesKey = GlobalKey();
  late final StreamSubscription<void> _documentClosed;
  late final Future<String> _versionFuture;
  ExternalStorage? _remote;
  _MobileTab _tab = _MobileTab.home;

  @override
  void initState() {
    super.initState();
    _versionFuture = getCurrentVersion();
    _remote = context.read<SettingsCubit>().state.getDefaultRemote();
    _documentClosed = context
        .read<ButterflyFileSystem>()
        .onDocumentClosed
        .listen((_) => _reloadFiles());
  }

  @override
  void dispose() {
    _documentClosed.cancel();
    super.dispose();
  }

  void _reloadFiles() {
    _filesViewKey.currentState?.reloadFileSystem();
    _recentFilesKey.currentState?.reload();
  }

  void updateRemote(ExternalStorage? remote) {
    setState(() {
      _remote = remote;
    });
  }

  void _switchTab(_MobileTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
  }

  Future<void> _createBlankCanvas(BuildContext context) async {
    final settings = context.read<SettingsCubit>().state;
    final templateSystem = context
        .read<ButterflyFileSystem>()
        .buildDefaultTemplateSystem();
    final template = await templateSystem.getDefaultFile(
      templateSystem.storage?.defaults['template'] ?? settings.defaultTemplate,
    );
    if (!context.mounted) return;
    await openNewDocument(
      context,
      false,
      template: template,
      remote: _remote?.identifier ?? settings.defaultRemote,
      autoSave: false,
    );
  }

  Future<void> _showLocalBackupMenu(BuildContext context) async {
    final loc = AppLocalizations.of(context);
    final palette = HaokeAtelierPalette.of(context);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: palette.accentChipBg,
                borderRadius: const BorderRadius.all(Radius.circular(12)),
              ),
              child: Icon(
                PhosphorIconsFill.archive,
                color: palette.accentText,
                size: 19,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                loc.localBackupRestore,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: .min,
          children: [
            _WarmDialogOptionCard(
              icon: PhosphorIconsLight.export,
              iconBg: palette.accentSoft,
              iconFg: palette.accentText,
              title: loc.exportAllFiles,
              onTap: () {
                Navigator.of(dialogContext).pop();
                exportData(context);
              },
            ),
            const SizedBox(height: 10),
            _WarmDialogOptionCard(
              icon: PhosphorIconsLight.arrowSquareIn,
              iconBg: palette.sageSoft,
              iconFg: palette.sageText,
              title: loc.restoreLocalBackup,
              subtitle: loc.restoreLocalBackupDescription,
              onTap: () {
                Navigator.of(dialogContext).pop();
                restoreDataFromZip(context, onRestored: _reloadFiles);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              MaterialLocalizations.of(dialogContext).closeButtonLabel,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileHeader(
    BuildContext context,
    HaokeAtelierPalette palette,
    bool hasNewerVersion,
  ) {
    final loc = AppLocalizations.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.all(Radius.circular(13)),
                boxShadow: [
                  BoxShadow(
                    color: palette.accent.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.all(Radius.circular(13)),
                child: Image.asset(
                  logoAsset,
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    localizedShortApplicationName(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: palette.ink,
                      letterSpacing: -0.2,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  FutureBuilder<String>(
                    future: _versionFuture,
                    builder: (context, snap) {
                      final ver = snap.data ?? '';
                      final sub = ver.isEmpty
                          ? loc.homeSubtitle
                          : '$ver · ${loc.homeSubtitle}';
                      return Text(
                        sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: palette.inkMuted,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            _FrostedHeaderIconButton(
              icon: PhosphorIconsLight.archive,
              tooltip: loc.localBackupRestore,
              color: palette.inkSecondary,
              onPressed: () => _showLocalBackupMenu(context),
            ),
            const SizedBox(width: 6),
            _FrostedHeaderIconButton(
              icon: PhosphorIconsLight.sparkle,
              tooltip: loc.whatsNew,
              color: palette.accentText,
              showDot: hasNewerVersion,
              onPressed: () {
                openReleaseNotes();
                context.read<SettingsCubit>().updateLastVersion();
              },
            ),
            const SizedBox(width: 6),
            _FrostedHeaderIconButton(
              icon: PhosphorIconsLight.bookOpen,
              tooltip: loc.documentation,
              color: palette.inkSecondary,
              onPressed: () => openHelp(['intro']),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingNewCanvasFab(
    BuildContext context,
    HaokeAtelierPalette palette,
    double bottomSafeInset,
  ) {
    final loc = AppLocalizations.of(context);
    final visible = _tab == _MobileTab.home;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    return Positioned(
      right: 16,
      bottom: bottomSafeInset + 84,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          duration: dur,
          opacity: visible ? 1 : 0,
          curve: Curves.easeOutCubic,
          child: AnimatedScale(
            duration: dur,
            scale: visible ? 1.0 : 0.90,
            curve: Curves.easeOutCubic,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: palette.primaryGradient,
                borderRadius: const BorderRadius.all(Radius.circular(22)),
                boxShadow: [
                  BoxShadow(
                    color: palette.accentDeep.withValues(alpha: 0.34),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: const BorderRadius.all(Radius.circular(22)),
                child: InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(22)),
                  onTap: () => _createBlankCanvas(context),
                  child: SizedBox(
                    height: 44,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsBold.plus,
                            size: 16,
                            color: palette.brightness == Brightness.dark
                                ? const Color(0xFF1F160A)
                                : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            loc.newCanvasButton,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: palette.brightness == Brightness.dark
                                  ? const Color(0xFF1F160A)
                                  : Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFloatingBottomDock(
    BuildContext context,
    HaokeAtelierPalette palette,
    double bottomSafeInset,
  ) {
    final loc = AppLocalizations.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dur = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    Widget buildItem({
      required _MobileTab tab,
      required String label,
      required PhosphorIconData icon,
      required PhosphorIconData activeIcon,
    }) {
      final selected = _tab == tab;
      return Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(16)),
            onTap: () => _switchTab(tab),
            child: AnimatedContainer(
              duration: dur,
              curve: Curves.easeOutCubic,
              padding: selected
                  ? const EdgeInsets.symmetric(horizontal: 18, vertical: 8)
                  : const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: selected ? palette.accentSoft : Colors.transparent,
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: selected
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PhosphorIcon(
                          activeIcon,
                          size: 19,
                          color: palette.accentText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: palette.accentText,
                          ),
                        ),
                      ],
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        PhosphorIcon(icon, size: 19, color: palette.inkMuted),
                        const SizedBox(height: 2),
                        Text(
                          label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // Opaque bottom edge guard so scrolled cards never bleed behind the gesture bar.
          IgnorePointer(
            child: Container(
              height: bottomSafeInset + 28,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    palette.canvasBase.withValues(alpha: 0),
                    palette.canvasBase,
                  ],
                  stops: const [0.0, 0.58],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, bottomSafeInset + 12),
            child: RepaintBoundary(
              child: Container(
                height: 58,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.all(Radius.circular(22)),
                  boxShadow: [
                    BoxShadow(
                      color: palette.dockShadow,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(22)),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: palette.dockBg,
                        borderRadius: const BorderRadius.all(
                          Radius.circular(22),
                        ),
                        border: Border.all(color: palette.cardRim, width: 1),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            buildItem(
                              tab: _MobileTab.home,
                              label: loc.home,
                              icon: PhosphorIconsLight.house,
                              activeIcon: PhosphorIconsFill.house,
                            ),
                            buildItem(
                              tab: _MobileTab.files,
                              label: loc.files,
                              icon: PhosphorIconsLight.folder,
                              activeIcon: PhosphorIconsFill.folder,
                            ),
                            buildItem(
                              tab: _MobileTab.settings,
                              label: loc.settings,
                              icon: PhosphorIconsLight.gear,
                              activeIcon: PhosphorIconsFill.gear,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final bottomSafeInset = MediaQuery.paddingOf(context).bottom;
    final isMobile = size.shortestSide < LeapBreakpoints.compact;
    final isMobileLandscape = isMobile && size.width > size.height;
    final isDesktop = !isMobile && size.width > LeapBreakpoints.expanded;
    final palette = HaokeAtelierPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return HaokeUpdateGate(
      enabled: !isMobile || _tab == _MobileTab.home,
      child: BlocBuilder<SettingsCubit, ButterflySettings>(
        buildWhen: (previous, current) =>
            previous.bannerVisibility != current.bannerVisibility ||
            previous.lastVersion != current.lastVersion,
        builder: (context, settings) {
          return FutureBuilder<bool>(
            future: context.read<SettingsCubit>().hasNewerVersion(),
            builder: (context, snapshot) {
              final hasNewerVersion = snapshot.data ?? false;
              final showBanner =
                  settings.bannerVisibility == .always ||
                  (settings.bannerVisibility == .onlyOnUpdates &&
                      hasNewerVersion);
              final appBar = WindowTitleBar<SettingsCubit, ButterflySettings>(
                title: isMobile || !showBanner
                    ? Column(
                        crossAxisAlignment: .start,
                        children: [
                          Text(localizedShortApplicationName(context)),
                          Text(
                            applicationVersionName,
                            style: TextTheme.of(context).labelMedium,
                          ),
                        ],
                      )
                    : Text(localizedApplicationName(context)),
                onlyShowOnDesktop: showBanner && isDesktop,
                actions: [
                  if (isMobile || !showBanner) ...[
                    if (isMobile)
                      IconButton(
                        icon: const PhosphorIcon(
                          PhosphorIconsLight.shootingStar,
                        ),
                        selectedIcon: const PhosphorIcon(
                          PhosphorIconsFill.shootingStar,
                        ),
                        tooltip: AppLocalizations.of(context).whatsNew,
                        isSelected: hasNewerVersion,
                        onPressed: () {
                          openReleaseNotes();
                          context.read<SettingsCubit>().updateLastVersion();
                        },
                      ),
                    IconButton(
                      icon: const PhosphorIcon(PhosphorIconsLight.archive),
                      tooltip: AppLocalizations.of(context).localBackupRestore,
                      onPressed: () => _showLocalBackupMenu(context),
                    ),
                    IconButton(
                      icon: const PhosphorIcon(PhosphorIconsLight.bookOpen),
                      tooltip: AppLocalizations.of(context).documentation,
                      onPressed: () => openHelp(['intro']),
                    ),
                    if (!isMobile)
                      IconButton(
                        icon: const PhosphorIcon(PhosphorIconsLight.gear),
                        tooltip: AppLocalizations.of(context).settings,
                        onPressed: () => openSettings(context),
                      ),
                    if (!isMobile)
                      _getBannerVisibilityWidget(context, settings),
                  ],
                ],
              );

              if (isMobile && !isMobileLandscape) {
                final homeBody = Column(
                  children: [
                    _buildMobileHeader(context, palette, hasNewerVersion),
                    Expanded(
                      child: ListView(
                        padding: EdgeInsets.fromLTRB(
                          0,
                          4,
                          0,
                          bottomSafeInset + 148,
                        ),
                        children: [
                          _QuickstartHomeView(
                            remote: _remote,
                            isMobile: true,
                            onReload: _reloadFiles,
                          ),
                          RecentFilesView(
                            key: _recentFilesKey,
                            replace: false,
                            asGrid: true,
                            onViewAllFiles: () => _switchTab(_MobileTab.files),
                            onCreateNewCanvas: () =>
                                _createBlankCanvas(context),
                          ),
                        ],
                      ),
                    ),
                  ],
                );

                return HaokeAtelierBackdrop(
                  child: Scaffold(
                    backgroundColor: Colors.transparent,
                    extendBody: true,
                    body: Stack(
                      children: [
                        Positioned.fill(
                          child: AnimatedSwitcher(
                            duration: reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                            switchInCurve: Curves.easeOutCubic,
                            switchOutCurve: Curves.easeInCubic,
                            transitionBuilder: (child, animation) =>
                                FadeTransition(opacity: animation, child: child),
                            child: KeyedSubtree(
                              key: ValueKey(_tab),
                              child: switch (_tab) {
                                _MobileTab.home => homeBody,
                                _MobileTab.files => FilesView(
                                  activeAsset: widget.selectedAsset,
                                  remote: _remote,
                                  isMobile: true,
                                  isPage: true,
                                  key: _filesViewKey,
                                  onRemoteChanged: (value) =>
                                      updateRemote(value),
                                ),
                                _MobileTab.settings => const SettingsPage(),
                              },
                            ),
                          ),
                        ),
                        _buildFloatingNewCanvasFab(
                          context,
                          palette,
                          bottomSafeInset,
                        ),
                        _buildFloatingBottomDock(
                          context,
                          palette,
                          bottomSafeInset,
                        ),
                      ],
                    ),
                  ),
                );
              }

              return HaokeAtelierBackdrop(
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  appBar: isMobile ? null : appBar,
                  body: isMobile
                      ? Row(
                          children: [
                            if (isMobileLandscape) ...[
                              NavigationRail(
                                destinations: [
                                  NavigationRailDestination(
                                    icon: const Icon(PhosphorIconsLight.house),
                                    selectedIcon: const Icon(
                                      PhosphorIconsFill.house,
                                    ),
                                    label: Text(
                                      AppLocalizations.of(context).home,
                                    ),
                                  ),
                                  NavigationRailDestination(
                                    icon: const Icon(
                                      PhosphorIconsLight.folder,
                                      textDirection: .ltr,
                                    ),
                                    selectedIcon: const Icon(
                                      PhosphorIconsFill.folder,
                                      textDirection: .ltr,
                                    ),
                                    label: Text(
                                      AppLocalizations.of(context).files,
                                    ),
                                  ),
                                  NavigationRailDestination(
                                    icon: const Icon(PhosphorIconsLight.gear),
                                    selectedIcon: const Icon(
                                      PhosphorIconsFill.gear,
                                    ),
                                    label: Text(
                                      AppLocalizations.of(context).settings,
                                    ),
                                  ),
                                ],
                                onDestinationSelected: (index) {
                                  _switchTab(_MobileTab.values[index]);
                                },
                                selectedIndex: _tab.index,
                                labelType: NavigationRailLabelType.selected,
                              ),
                              const VerticalDivider(width: 1),
                            ],
                            Expanded(
                              child: DefaultTabController(
                                length: 1,
                                child: switch (_tab) {
                                  _MobileTab.home => Column(
                                    children: [
                                      _buildMobileHeader(
                                        context,
                                        palette,
                                        hasNewerVersion,
                                      ),
                                      Expanded(
                                        child: ListView(
                                          padding: const EdgeInsets.only(
                                            bottom: 32,
                                          ),
                                          children: [
                                            _QuickstartHomeView(
                                              remote: _remote,
                                              isMobile: true,
                                              onReload: _reloadFiles,
                                            ),
                                            RecentFilesView(
                                              key: _recentFilesKey,
                                              replace: false,
                                              asGrid: true,
                                              onViewAllFiles: () =>
                                                  _switchTab(_MobileTab.files),
                                              onCreateNewCanvas: () =>
                                                  _createBlankCanvas(context),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  _MobileTab.files => FilesView(
                                    activeAsset: widget.selectedAsset,
                                    remote: _remote,
                                    isMobile: true,
                                    isPage: true,
                                    key: _filesViewKey,
                                    onRemoteChanged: (value) =>
                                        updateRemote(value),
                                  ),
                                  _MobileTab.settings => const SettingsPage(),
                                },
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Container(
                              margin: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              constraints: const BoxConstraints(maxWidth: 1400),
                              child: Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  _HeaderHomeView(
                                    hasNewerVersion: hasNewerVersion,
                                    isDesktop: isDesktop,
                                    showBanner: showBanner,
                                  ),
                                  const SizedBox(height: 16),
                                  if (isDesktop)
                                    Row(
                                      crossAxisAlignment: .start,
                                      children: [
                                        Expanded(
                                          child: FilesView(
                                            activeAsset: widget.selectedAsset,
                                            remote: _remote,
                                            isMobile: false,
                                            key: _filesViewKey,
                                            onRemoteChanged: (value) =>
                                                updateRemote(value),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        SizedBox(
                                          width: 350,
                                          child: _QuickstartHomeView(
                                            remote: _remote,
                                            isMobile: false,
                                            onReload: _reloadFiles,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    Column(
                                      children: [
                                        _QuickstartHomeView(
                                          remote: _remote,
                                          isMobile: true,
                                          onReload: _reloadFiles,
                                        ),
                                        const SizedBox(height: 32),
                                        FilesView(
                                          activeAsset: widget.selectedAsset,
                                          remote: _remote,
                                          isMobile: true,
                                          key: _filesViewKey,
                                          onRemoteChanged: (value) =>
                                              updateRemote(value),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FrostedHeaderIconButton extends StatelessWidget {
  final PhosphorIconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onPressed;
  final bool showDot;

  const _FrostedHeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onPressed,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.controlSurface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          border: Border.all(color: palette.cardRim, width: 1),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            onTap: onPressed,
            child: SizedBox(
              width: 36,
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  PhosphorIcon(icon, size: 18, color: color),
                  if (showDot)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: palette.dotAlert,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WarmDialogOptionCard extends StatelessWidget {
  final PhosphorIconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  const _WarmDialogOptionCard({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.all(Radius.circular(15)),
        border: Border.all(color: palette.hairline),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: const BorderRadius.all(Radius.circular(15)),
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(15)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: const BorderRadius.all(Radius.circular(10)),
                  ),
                  child: Icon(icon, size: 17, color: iconFg),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.ink,
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 11,
                            color: palette.inkMuted,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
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
