import 'package:butterfly/services/updates/haoke_updates.dart';
import 'package:butterfly/services/updates/update_manifest.dart';
import 'package:butterfly/services/updates/update_service.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

enum _UpdateChoice { later, ignore, view }

bool _canPresent(BuildContext context) {
  if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) {
    return false;
  }
  final state = WidgetsBinding.instance.lifecycleState;
  return state == null || state == AppLifecycleState.resumed;
}

Future<void> showHaokeUpdateDialog(
  BuildContext context,
  UpdateService service,
  UpdateCheckResult result, {
  bool automatic = false,
}) async {
  final release = result.release;
  if (!_canPresent(context) ||
      release == null ||
      result.expiresAt == null ||
      !result.expiresAt!.isAfter(service.clock())) {
    return;
  }
  Future<_UpdateChoice?>? dialog;
  if (!await service.present(
    result,
    automatic: automatic,
    canPresent: () => _canPresent(context),
    show: () {
      dialog = showDialog<_UpdateChoice>(
        context: context,
        builder: (_) => HaokeUpdateDialog(release: release),
      );
    },
  )) {
    return;
  }
  final choice = await dialog!;
  try {
    if (choice == _UpdateChoice.ignore) {
      await service.ignore(release);
    } else if (choice == _UpdateChoice.later) {
      await service.snooze(release);
    }
    if (choice == _UpdateChoice.view &&
        context.mounted &&
        _canPresent(context)) {
      if (!result.expiresAt!.isAfter(service.clock()) ||
          !await launchUrl(
            release.pageUrl,
            mode: LaunchMode.externalApplication,
          )) {
        if (context.mounted) {
          await showHaokeUpdateStatus(context, UpdateCheckStatus.unavailable);
        }
      }
    }
  } catch (_) {
    if (context.mounted) {
      await showHaokeUpdateStatus(context, UpdateCheckStatus.unavailable);
    }
  }
}

class HaokeUpdateDialog extends StatelessWidget {
  const HaokeUpdateDialog({super.key, required this.release});
  final UpdateRelease release;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final palette = HaokeAtelierPalette.of(context);
    final language = Localizations.localeOf(context).languageCode == 'zh'
        ? 'zh'
        : 'en';
    final notesText = release.notes[language] ?? release.notes['en'] ?? '';
    return AlertDialog(
      scrollable: true,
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
              PhosphorIconsFill.sparkle,
              color: palette.accentText,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              loc.haokeUpdateAvailable,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: palette.ink,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: const BorderRadius.all(Radius.circular(99)),
              ),
              child: Text(
                'v${release.versionName}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: palette.accentText,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              notesText,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.5,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              loc.haokeUpdateBrowserHint,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, _UpdateChoice.ignore),
          child: Text(loc.haokeUpdateIgnore),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _UpdateChoice.later),
          child: Text(loc.haokeUpdateLater),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.pop(context, _UpdateChoice.view),
          icon: const PhosphorIcon(PhosphorIconsLight.arrowSquareOut, size: 17),
          label: Text(loc.haokeUpdateView),
        ),
      ],
    );
  }
}

Future<void> showHaokeUpdateStatus(
  BuildContext context,
  UpdateCheckStatus status,
) {
  if (!_canPresent(context)) return Future<void>.value();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      final loc = AppLocalizations.of(dialogContext);
      final palette = HaokeAtelierPalette.of(dialogContext);
      final message = switch (status) {
        UpdateCheckStatus.current => loc.haokeUpdateCurrent,
        UpdateCheckStatus.invalid => loc.haokeUpdateInvalid,
        UpdateCheckStatus.unsupported => loc.haokeUpdateUnsupported,
        UpdateCheckStatus.incompatible => loc.haokeUpdateIncompatible,
        _ => loc.haokeUpdateUnavailable,
      };
      return AlertDialog(
        title: Text(
          loc.haokeCheckUpdates,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: palette.ink,
          ),
        ),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              MaterialLocalizations.of(dialogContext).closeButtonLabel,
            ),
          ),
        ],
      );
    },
  );
}

Future<void> runManualHaokeUpdateCheck(
  BuildContext context, {
  Future<UpdateService?> Function()? loadService,
}) async {
  try {
    final service = await (loadService ?? HaokeUpdates.instance.service)();
    if (!context.mounted) return;
    final result = service == null
        ? const UpdateCheckResult(UpdateCheckStatus.unsupported)
        : await service.check(manual: true);
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (service != null && result.status == UpdateCheckStatus.available) {
      await showHaokeUpdateDialog(context, service, result);
    } else {
      await showHaokeUpdateStatus(context, result.status);
    }
  } catch (_) {
    if (context.mounted) {
      await showHaokeUpdateStatus(context, UpdateCheckStatus.unavailable);
    }
  }
}

class HaokeUpdateTile extends StatefulWidget {
  const HaokeUpdateTile({super.key, this.loadService});
  final Future<UpdateService?> Function()? loadService;

  @override
  State<HaokeUpdateTile> createState() => _HaokeUpdateTileState();
}

class _HaokeUpdateTileState extends State<HaokeUpdateTile> {
  bool _busy = false;

  Future<void> _check() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await runManualHaokeUpdateCheck(
        context,
        loadService: widget.loadService,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final palette = HaokeAtelierPalette.of(context);
    return ListTile(
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: palette.accentChipBg,
          borderRadius: const BorderRadius.all(Radius.circular(11)),
        ),
        child: Icon(
          PhosphorIconsFill.cloudArrowDown,
          color: palette.accentText,
          size: 19,
        ),
      ),
      title: Text(
        loc.haokeCheckUpdates,
        style: TextStyle(fontWeight: FontWeight.w700, color: palette.ink),
      ),
      subtitle: Text(
        loc.haokeCheckUpdatesSubtitle,
        style: TextStyle(fontSize: 12, color: palette.inkMuted),
      ),
      trailing: _busy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(PhosphorIconsLight.caretRight, color: palette.inkMuted),
      onTap: _busy ? null : _check,
    );
  }
}
