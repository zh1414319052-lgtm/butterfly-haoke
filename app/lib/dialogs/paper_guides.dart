import 'dart:math' as math;

import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly/cubits/editor_controller.dart';
import 'package:butterfly/cubits/transform.dart';
import 'package:butterfly/dialogs/export/batch.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:dart_leap/dart_leap.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

enum PaperGuidePreset {
  a4('A4', 794, 1123, false),
  b5('B5', 665, 945, false),
  widescreen('16:9', 1280, 720, true),
  letter('Letter', 816, 1056, false);

  final String label;
  final double defaultWidth;
  final double defaultHeight;
  final bool defaultLandscape;

  const PaperGuidePreset(
    this.label,
    this.defaultWidth,
    this.defaultHeight,
    this.defaultLandscape,
  );

  Size resolveSize({required bool landscape}) {
    final shortEdge = math.min(defaultWidth, defaultHeight);
    final longEdge = math.max(defaultWidth, defaultHeight);
    return landscape ? Size(longEdge, shortEdge) : Size(shortEdge, longEdge);
  }
}

enum _PaperPatternOption { keep, ruled, grid, dotted }

/// Opens the standard paper page guides and paged PDF export dialog.
Future<void> showPaperGuidesDialog(
  BuildContext context, {
  DocumentBloc? bloc,
  EditorController? editorController,
}) {
  final resolvedBloc = bloc ?? context.read<DocumentBloc>();
  final resolvedController =
      editorController ?? context.read<EditorController>();
  final hostContext = Navigator.of(context).context;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: resolvedBloc),
        BlocProvider.value(value: resolvedController.transformCubit),
      ],
      child: RepositoryProvider.value(
        value: resolvedController,
        child: _PaperGuidesDialog(hostContext: hostContext),
      ),
    ),
  );
}

/// Immediately opens the multi-page PDF export dialog prefilled with all page
/// areas ordered top-to-bottom, left-to-right.
Future<void> exportPagedPdfFromAreas(
  BuildContext context, {
  DocumentBloc? bloc,
}) async {
  final resolvedBloc = bloc ?? context.read<DocumentBloc>();
  final state = resolvedBloc.state;
  if (state is! DocumentLoadSuccess) return;
  final loc = AppLocalizations.of(context);
  final sortedAreas = _sortedPageAreas(state.page.areas);
  if (sortedAreas.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(loc.paperGuidesNoAreas)),
    );
    return;
  }
  final presets = sortedAreas
      .map(
        (area) => AreaPreset(
          page: state.pageName,
          name: area.name,
          area: area,
        ),
      )
      .toList();
  await showExportDialog(
    context,
    bloc: resolvedBloc,
    format: .pdf,
    areas: presets,
  );
}

List<Area> _sortedPageAreas(List<Area> areas) {
  final list = List<Area>.from(areas);
  list.sort((a, b) {
    final dy = a.position.y.compareTo(b.position.y);
    if (dy != 0 && (a.position.y - b.position.y).abs() > 24) return dy;
    return a.position.x.compareTo(b.position.x);
  });
  return list;
}

String _uniqueAreaName(Set<String> used, String prefix, int startIndex) {
  var index = startIndex;
  while (true) {
    final candidate = '$prefix/$index';
    if (!used.contains(candidate)) {
      used.add(candidate);
      return candidate;
    }
    index++;
  }
}

class _PaperGuidesDialog extends StatefulWidget {
  final BuildContext hostContext;

  const _PaperGuidesDialog({required this.hostContext});

  @override
  State<_PaperGuidesDialog> createState() => _PaperGuidesDialogState();
}

class _PaperGuidesDialogState extends State<_PaperGuidesDialog> {
  PaperGuidePreset _preset = .a4;
  bool _landscape = false;
  int _pageCount = 3;
  double _gap = 40;
  _PaperPatternOption _pattern = .keep;
  double _spacing = 40;

  void _selectPreset(PaperGuidePreset preset) {
    setState(() {
      _preset = preset;
      _landscape = preset.defaultLandscape;
    });
  }

  void _applyOptionalPattern(DocumentBloc bloc, DocumentLoadSuccess state) {
    if (_pattern == .keep) return;
    final currentBg = state.page.backgrounds.firstOrNull;
    final baseColor = currentBg?.defaultColor ?? SRGBColor.white;
    final isDark =
        ThemeData.estimateBrightnessForColor(Color(baseColor.value)) ==
        Brightness.dark;
    final lineColor = isDark
        ? const SRGBColor(0xFF424752)
        : const SRGBColor(0xFFB8C4D4);
    final PatternTexture texture = switch (_pattern) {
      .keep => PatternTexture(boxColor: baseColor),
      .ruled => PatternTexture(
        boxColor: baseColor,
        boxHeight: _spacing,
        boxXColor: lineColor,
        boxYColor: lineColor,
      ),
      .grid => PatternTexture(
        boxColor: baseColor,
        boxWidth: _spacing,
        boxHeight: _spacing,
        boxXColor: lineColor,
        boxYColor: lineColor,
      ),
      .dotted => PatternTexture(
        boxColor: baseColor,
        boxWidth: _spacing,
        boxHeight: _spacing,
        boxXCount: 1,
        boxYCount: 2,
        boxXStroke: math.max(3, _spacing * 0.12),
        boxYStroke: math.max(12, _spacing * 0.85),
        boxXColor: lineColor,
        boxYColor: baseColor,
      ),
    };
    bloc.add(
      DocumentBackgroundsChanged(
        [Background.texture(texture: texture)],
        pageName: state.pageName,
      ),
    );
  }

  void _generatePageFrames() {
    final bloc = context.read<DocumentBloc>();
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final controller = context.read<EditorController>();
    final size = _preset.resolveSize(landscape: _landscape);
    final existing = state.page.areas;
    final usedNames = existing.map((a) => a.name).toSet();

    double startX = 0;
    double startY = 0;
    if (existing.isNotEmpty) {
      final sorted = _sortedPageAreas(existing);
      final bottomMost = sorted.reduce(
        (a, b) =>
            (a.position.y + a.height) >= (b.position.y + b.height) ? a : b,
      );
      startX = bottomMost.position.x;
      startY = bottomMost.position.y + bottomMost.height + _gap;
    }

    final created = <AreaPreset>[];
    for (var i = 0; i < _pageCount; i++) {
      final name = _uniqueAreaName(usedNames, _preset.label, i + 1);
      final area = Area(
        name: name,
        width: size.width,
        height: size.height,
        position: math.Point<double>(startX, startY + i * (size.height + _gap)),
        isInitial: existing.isEmpty && i == 0,
      );
      created.add(AreaPreset(page: state.pageName, area: area, name: name));
    }

    _applyOptionalPattern(bloc, state);
    bloc.add(AreasCreated(created));
    final firstArea = created.first.area;
    if (firstArea != null) {
      final viewport = controller.rendererCubit.state.cameraViewport;
      context.read<TransformCubit>().teleportToArea(
        firstArea,
        viewport.toSize(),
        viewport.resolution,
      );
      bloc.delayedBake();
    }

    final loc = AppLocalizations.of(context);
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(widget.hostContext)?.showSnackBar(
      SnackBar(content: Text(loc.paperGuidesCreated(_pageCount))),
    );
  }

  void _appendNextFrame() {
    final bloc = context.read<DocumentBloc>();
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final controller = context.read<EditorController>();
    final existing = state.page.areas;
    final usedNames = existing.map((a) => a.name).toSet();
    final fallbackSize = _preset.resolveSize(landscape: _landscape);

    double width = fallbackSize.width;
    double height = fallbackSize.height;
    double x = 0;
    double y = 0;
    String prefix = _preset.label;
    if (existing.isNotEmpty) {
      final bottomMost = existing.reduce(
        (a, b) =>
            (a.position.y + a.height) >= (b.position.y + b.height) ? a : b,
      );
      width = bottomMost.width;
      height = bottomMost.height;
      x = bottomMost.position.x;
      y = bottomMost.position.y + bottomMost.height + _gap;
      if (bottomMost.group.isNotEmpty) {
        prefix = bottomMost.group;
      }
    }

    final name = _uniqueAreaName(usedNames, prefix, existing.length + 1);
    final area = Area(
      name: name,
      width: width,
      height: height,
      position: math.Point<double>(x, y),
    );
    bloc.add(
      AreasCreated([AreaPreset(page: state.pageName, area: area, name: name)]),
    );
    final viewport = controller.rendererCubit.state.cameraViewport;
    context.read<TransformCubit>().teleportToArea(
      area,
      viewport.toSize(),
      viewport.resolution,
    );
    bloc.delayedBake();

    final loc = AppLocalizations.of(context);
    Navigator.of(context).pop();
    ScaffoldMessenger.maybeOf(widget.hostContext)?.showSnackBar(
      SnackBar(content: Text(loc.paperGuidesCreated(1))),
    );
  }

  Future<void> _exportPagedPdf() async {
    final bloc = context.read<DocumentBloc>();
    Navigator.of(context).pop();
    await exportPagedPdfFromAreas(widget.hostContext, bloc: bloc);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final state = context.watch<DocumentBloc>().state;
    final areaCount = state is DocumentLoadSuccess ? state.page.areas.length : 0;
    final size = _preset.resolveSize(landscape: _landscape);

    return AlertDialog(
      title: Row(
        spacing: 8,
        children: [
          const PhosphorIcon(PhosphorIconsLight.fileText),
          Expanded(child: Text(loc.paperGuides)),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            children: [
              Text(
                loc.paperGuidesDescription,
                style: TextTheme.of(context).bodySmall,
              ),
              const SizedBox(height: 12),
              Text(loc.paperPreset, style: TextTheme.of(context).titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: PaperGuidePreset.values.map((preset) {
                  return ChoiceChip(
                    label: Text(preset.label),
                    selected: _preset == preset,
                    onSelected: (_) => _selectPreset(preset),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: false,
                          icon: const PhosphorIcon(
                            PhosphorIconsLight.deviceMobile,
                            size: 16,
                          ),
                          label: Text(loc.paperPortrait),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          icon: const PhosphorIcon(
                            PhosphorIconsLight.monitor,
                            size: 16,
                          ),
                          label: Text(loc.paperLandscape),
                        ),
                      ],
                      selected: {_landscape},
                      onSelectionChanged: (sel) {
                        if (sel.isEmpty) return;
                        setState(() => _landscape = sel.first);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${size.width.round()} × ${size.height.round()} px',
                style: TextTheme.of(context).labelMedium,
                textAlign: .end,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${loc.paperPageCount}: $_pageCount',
                      style: TextTheme.of(context).titleSmall,
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _pageCount > 1
                        ? () => setState(() => _pageCount--)
                        : null,
                    icon: const PhosphorIcon(PhosphorIconsLight.minus),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: _pageCount < 20
                        ? () => setState(() => _pageCount++)
                        : null,
                    icon: const PhosphorIcon(PhosphorIconsLight.plus),
                  ),
                ],
              ),
              Slider(
                value: _pageCount.toDouble(),
                min: 1,
                max: 20,
                divisions: 19,
                label: '$_pageCount',
                onChanged: (v) => setState(() => _pageCount = v.round()),
              ),
              const Divider(),
              Text(
                loc.paperGridPattern,
                style: TextTheme.of(context).titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(loc.paperPatternKeep),
                    selected: _pattern == .keep,
                    onSelected: (_) => setState(() => _pattern = .keep),
                  ),
                  ChoiceChip(
                    label: Text(loc.ruled),
                    selected: _pattern == .ruled,
                    onSelected: (_) => setState(() => _pattern = .ruled),
                  ),
                  ChoiceChip(
                    label: Text(loc.quad),
                    selected: _pattern == .grid,
                    onSelected: (_) => setState(() => _pattern = .grid),
                  ),
                  ChoiceChip(
                    label: Text(loc.dotted),
                    selected: _pattern == .dotted,
                    onSelected: (_) => setState(() => _pattern = .dotted),
                  ),
                ],
              ),
              if (_pattern != .keep) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('${loc.paperLineSpacing}: ${_spacing.round()} px'),
                    Expanded(
                      child: Slider(
                        value: _spacing,
                        min: 20,
                        max: 80,
                        divisions: 12,
                        label: '${_spacing.round()} px',
                        onChanged: (v) => setState(() => _spacing = v),
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _appendNextFrame,
                    icon: const PhosphorIcon(PhosphorIconsLight.filePlus),
                    label: Text(loc.appendNextPageFrame),
                  ),
                  FilledButton.tonalIcon(
                    onPressed: areaCount > 0 ? _exportPagedPdf : null,
                    icon: const PhosphorIcon(PhosphorIconsLight.filePdf),
                    label: Text(loc.exportPagedPdf(areaCount)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton.icon(
          onPressed: _generatePageFrames,
          icon: const PhosphorIcon(PhosphorIconsLight.squaresFour),
          label: Text(loc.generatePageFrames),
        ),
      ],
    );
  }
}
