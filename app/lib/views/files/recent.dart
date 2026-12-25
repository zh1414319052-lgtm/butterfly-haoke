import 'dart:typed_data';

import 'package:butterfly/api/file_system.dart';
import 'package:butterfly/api/open.dart';
import 'package:butterfly/cubits/settings.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:butterfly/views/files/card.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lw_file_system/lw_file_system.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

class RecentFilesView extends StatefulWidget {
  final bool replace, asGrid;
  final void Function(FileSystemEntity<NoteFile> entity)? onFileTap;
  final VoidCallback? onViewAllFiles;
  final VoidCallback? onCreateNewCanvas;

  const RecentFilesView({
    super.key,
    required this.replace,
    this.asGrid = false,
    this.onFileTap,
    this.onViewAllFiles,
    this.onCreateNewCanvas,
  });

  @override
  State<RecentFilesView> createState() => RecentFilesViewState();
}

class RecentFilesViewState extends State<RecentFilesView> {
  late Stream<List<FileSystemEntity<NoteFile>>> _stream;
  late final ButterflyFileSystem _fileSystem;
  final ScrollController _recentScrollController = .new();

  @override
  void initState() {
    super.initState();
    _fileSystem = context.read<ButterflyFileSystem>();
    _setStream(context.read<SettingsCubit>().state);
  }

  @override
  void dispose() {
    _recentScrollController.dispose();
    super.dispose();
  }

  void _setStream(ButterflySettings settings) =>
      _stream = GeneralDirectoryFileSystem.fetchAssetsGlobalSync(
        settings.history,
        _fileSystem.buildAllDocumentSystems(),
      );

  Widget _getHorizontalItem(FileSystemEntity<NoteFile> entity) {
    final settings = context.read<SettingsCubit>().state;
    FileMetadata? metadata;
    Uint8List? thumbnail;
    if (entity is FileSystemFile<NoteFile>) {
      final storage = settings.getRemote(entity.location.remote);
      final data = entity.data == null
          ? null
          : displayConnectionNoteFile(storage, entity.data!);
      metadata = data?.getMetadata();
      if (settings.showThumbnails) {
        thumbnail = data?.getThumbnail();
      }
    }
    return AssetCard(
      metadata: metadata,
      thumbnail: thumbnail,
      name: _getDisplayName(entity.location, settings.hideExtension),
      tooltip: entity.identifier,
      height: double.infinity,
      onTap: () async {
        if (widget.onFileTap != null) {
          widget.onFileTap!(entity);
          return;
        }
        await openFile(context, widget.replace, entity.location);
        if (mounted) reload();
      },
    );
  }

  Widget _getGridCard(
    BuildContext context,
    FileSystemEntity<NoteFile> entity,
  ) {
    final settings = context.read<SettingsCubit>().state;
    final palette = HaokeAtelierPalette.of(context);
    FileMetadata? metadata;
    Uint8List? thumbnail;
    DateTime? updatedAt;
    if (entity is FileSystemFile<NoteFile>) {
      final storage = settings.getRemote(entity.location.remote);
      final data = entity.data == null
          ? null
          : displayConnectionNoteFile(storage, entity.data!);
      metadata = data?.getMetadata();
      if (settings.showThumbnails) {
        thumbnail = data?.getThumbnail();
      }
      updatedAt = metadata?.updatedAt ?? entity.lastModified;
    }

    final displayName = (metadata?.name.isNotEmpty ?? false)
        ? metadata!.name
        : _getDisplayName(entity.location, settings.hideExtension);
    final metaLine = _formatMeta(context, updatedAt, entity.location);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.cardSurface,
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        border: Border.all(color: palette.cardRim, width: 1),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () async {
              if (widget.onFileTap != null) {
                widget.onFileTap!(entity);
                return;
              }
              await openFile(context, widget.replace, entity.location);
              if (mounted) reload();
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 92,
                  decoration: BoxDecoration(
                    color: palette.brightness == Brightness.dark
                        ? const Color(0xFF191B22)
                        : const Color(0xFFFFFEFA),
                    border: Border(
                      bottom: BorderSide(color: palette.hairline, width: 1),
                    ),
                  ),
                  child: thumbnail != null && thumbnail.isNotEmpty
                      ? Image.memory(
                          thumbnail,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) =>
                              _RecentNotePlaceholder(palette: palette),
                        )
                      : _RecentNotePlaceholder(palette: palette),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                            height: 1.32,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          metaLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: palette.inkMuted,
                          ),
                        ),
                      ],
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

  String _formatMeta(
    BuildContext context,
    DateTime? updatedAt,
    AssetLocation location,
  ) {
    final locale = Localizations.localeOf(context).languageCode;
    final ext = location.fileExtension.isNotEmpty
        ? '.${location.fileExtension}'
        : '.bfly';
    if (updatedAt == null) return ext;
    final now = DateTime.now();
    final sameDay =
        updatedAt.year == now.year &&
        updatedAt.month == now.month &&
        updatedAt.day == now.day;
    final hm = DateFormat.Hm(locale).format(updatedAt);
    if (sameDay) {
      return locale == 'zh' ? '今天 $hm · $ext' : 'Today $hm · $ext';
    }
    final md = DateFormat.MMMd(locale).format(updatedAt);
    return '$md $hm · $ext';
  }

  void reload([ButterflySettings? settings]) => setState(
    () => _setStream(settings ?? context.read<SettingsCubit>().state),
  );

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final palette = HaokeAtelierPalette.of(context);

    return BlocListener<SettingsCubit, ButterflySettings>(
      listenWhen: (previous, current) =>
          previous.history != current.history ||
          previous.hideExtension != current.hideExtension ||
          previous.showThumbnails != current.showThumbnails,
      listener: (_, state) => reload(state),
      child: StreamBuilder<List<FileSystemEntity<NoteFile>>>(
        stream: _stream,
        builder: (context, snapshot) {
          final files = snapshot.data ?? [];
          if (!widget.asGrid) {
            if (files.isEmpty) return const SizedBox.shrink();
            return SizedBox(
              height: 128,
              child: Scrollbar(
                controller: _recentScrollController,
                child: ListView.builder(
                  controller: _recentScrollController,
                  scrollDirection: .horizontal,
                  itemCount: files.length,
                  itemBuilder: (context, index) =>
                      _getHorizontalItem(files[index]),
                ),
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Text(
                      loc.recentNotesTitle,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      loc.recentNotesCount(files.length),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: palette.inkMuted,
                      ),
                    ),
                    const Spacer(),
                    if (widget.onViewAllFiles != null)
                      InkWell(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(8),
                        ),
                        onTap: widget.onViewAllFiles,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                loc.allFilesAction,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accentText,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                PhosphorIconsBold.caretRight,
                                size: 12,
                                color: palette.accentText,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (files.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: palette.cardSurface,
                      borderRadius: const BorderRadius.all(Radius.circular(20)),
                      border: Border.all(color: palette.cardRim),
                      boxShadow: [
                        BoxShadow(
                          color: palette.cardShadow,
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 26,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: palette.accentSoft,
                              borderRadius: const BorderRadius.all(
                                Radius.circular(16),
                              ),
                            ),
                            child: Icon(
                              PhosphorIconsFill.notebook,
                              size: 24,
                              color: palette.accentText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            loc.recentNotesEmptyTitle,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: palette.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            loc.recentNotesEmptyHint,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: palette.inkMuted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    mainAxisExtent: 162,
                  ),
                  itemCount: files.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemBuilder: (context, index) =>
                      _getGridCard(context, files[index]),
                ),
            ],
          );
        },
      ),
    );
  }

  String _getDisplayName(AssetLocation location, bool hideExtension) {
    final path = location.pathWithoutLeadingSlash;
    if (!hideExtension) return path;

    final fileName = location.fileName;
    final fileNameWithoutExtension = location.fileNameWithoutExtension;
    if (fileName == fileNameWithoutExtension) return path;

    return path.replaceRange(
      path.length - fileName.length,
      path.length,
      fileNameWithoutExtension,
    );
  }
}

class _RecentNotePlaceholder extends StatelessWidget {
  final HaokeAtelierPalette palette;
  const _RecentNotePlaceholder({required this.palette});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _NoteLinesPainter(
        lineColor: palette.brightness == Brightness.dark
            ? const Color(0xFF282E3A)
            : const Color(0xFFE5ECF4),
        accentColor: palette.accentLight.withValues(alpha: 0.72),
      ),
    );
  }
}

class _NoteLinesPainter extends CustomPainter {
  final Color lineColor;
  final Color accentColor;
  const _NoteLinesPainter({required this.lineColor, required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = lineColor
      ..strokeWidth = 0.9;
    for (double y = 18; y < size.height; y += 16) {
      canvas.drawLine(Offset(10, y), Offset(size.width - 10, y), p);
    }
    final accent = Paint()
      ..color = accentColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.56)
      ..quadraticBezierTo(
        size.width * 0.38,
        size.height * 0.28,
        size.width * 0.56,
        size.height * 0.50,
      )
      ..quadraticBezierTo(
        size.width * 0.72,
        size.height * 0.68,
        size.width * 0.84,
        size.height * 0.36,
      );
    canvas.drawPath(path, accent);
  }

  @override
  bool shouldRepaint(_NoteLinesPainter old) =>
      old.lineColor != lineColor || old.accentColor != accentColor;
}
