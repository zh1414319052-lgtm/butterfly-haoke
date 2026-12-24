import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly/cubits/editor_controller.dart';
import 'package:butterfly/helpers/rect.dart';
import 'package:butterfly/renderers/renderer.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:collection/collection.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Holds the split-screen reference view state for one editor session.
class SplitReferenceController extends ChangeNotifier {
  bool _enabled = false;
  String? _pageName;
  double _ratio = 0.4;

  bool get enabled => _enabled;
  String? get pageName => _pageName;
  double get ratio => _ratio;

  void toggle({String? fallbackPageName}) {
    _enabled = !_enabled;
    if (_enabled && (_pageName == null || _pageName!.isEmpty)) {
      _pageName = fallbackPageName;
    }
    notifyListeners();
  }

  void setEnabled(bool value, {String? fallbackPageName}) {
    if (_enabled == value) return;
    _enabled = value;
    if (_enabled && (_pageName == null || _pageName!.isEmpty)) {
      _pageName = fallbackPageName;
    }
    notifyListeners();
  }

  void selectPage(String pageName) {
    if (_pageName == pageName) return;
    _pageName = pageName;
    notifyListeners();
  }

  void setRatio(double value) {
    final clamped = value.clamp(0.25, 0.65);
    if ((_ratio - clamped).abs() < 0.005) return;
    _ratio = clamped;
    notifyListeners();
  }
}

/// Interactive reference page viewer that sits beside or above the main canvas.
class SplitPageReferencePane extends StatefulWidget {
  final SplitReferenceController controller;
  final bool verticalSplit;

  const SplitPageReferencePane({
    super.key,
    required this.controller,
    required this.verticalSplit,
  });

  @override
  State<SplitPageReferencePane> createState() => _SplitPageReferencePaneState();
}

class _SplitPageReferencePaneState extends State<SplitPageReferencePane> {
  final TransformationController _viewerController = TransformationController();
  Uint8List? _renderedBytes;
  Size? _renderedLogicalSize;
  String? _renderedPageName;
  bool _loading = false;
  String? _error;
  int _renderGeneration = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _renderSelectedPage());
  }

  @override
  void didUpdateWidget(covariant SplitPageReferencePane oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _renderSelectedPage(force: true);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    _viewerController.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted) return;
    _renderSelectedPage();
  }

  String _resolvePageName(DocumentLoadSuccess state) {
    final pages = state.data.getPages(true);
    if (pages.isEmpty) return state.pageName;
    final desired = widget.controller.pageName;
    if (desired != null && pages.contains(desired)) return desired;
    final currentIdx = pages.indexOf(state.pageName);
    if (pages.length > 1) {
      if (currentIdx + 1 < pages.length) return pages[currentIdx + 1];
      if (currentIdx - 1 >= 0) return pages[currentIdx - 1];
    }
    return state.pageName;
  }

  Future<Rect> _computePageRenderRect(
    DocumentLoadSuccess state,
    DocumentPage page,
    EditorController controller,
  ) async {
    final initialArea =
        page.areas.firstWhereOrNull((a) => a.isInitial) ??
        page.areas.firstOrNull;
    if (initialArea != null && initialArea.width > 1 && initialArea.height > 1) {
      return initialArea.rect;
    }

    Rect? bounds;
    final renderers = page.content.map(Renderer.fromInstance).toList();
    try {
      for (final renderer in renderers) {
        await renderer.setup(
          controller.transformCubit,
          state.data,
          state.assetService,
          page,
        );
        final rect = renderer.expandedRect ?? renderer.rect;
        if (rect != null && rect.isFinite && !rect.isEmpty) {
          bounds = bounds?.expandToInclude(rect) ?? rect;
        }
      }
    } finally {
      for (final renderer in renderers) {
        renderer.dispose();
      }
    }
    if (bounds != null && bounds.width > 1 && bounds.height > 1) {
      final pad = math.max(24.0, math.max(bounds.width, bounds.height) * 0.04);
      return bounds.inflate(pad);
    }
    return const Rect.fromLTWH(0, 0, 794, 1123);
  }

  Future<void> _renderSelectedPage({bool force = false}) async {
    if (!mounted) return;
    final bloc = context.read<DocumentBloc>();
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final targetPageName = _resolvePageName(state);
    if (!force &&
        _renderedPageName == targetPageName &&
        _renderedBytes != null) {
      return;
    }
    final generation = ++_renderGeneration;
    setState(() {
      _loading = true;
      _error = null;
      _renderedPageName = targetPageName;
    });

    try {
      final page = targetPageName == state.pageName
          ? state.page
          : state.data.getPage(targetPageName);
      if (page == null) {
        if (mounted && generation == _renderGeneration) {
          setState(() {
            _loading = false;
            _renderedBytes = null;
            _error = AppLocalizations.of(context).error;
          });
        }
        return;
      }
      final editorController = context.read<EditorController>();
      final rect = await _computePageRenderRect(state, page, editorController);
      if (!mounted || generation != _renderGeneration) return;
      final maxEdge = math.max(rect.width, rect.height);
      final quality = (1600.0 / math.max(1.0, maxEdge)).clamp(0.4, 2.0);
      final data = await editorController.rendererCubit.render(
        editorController,
        state.data,
        page,
        state.info,
        ImageExportOptions(
          width: rect.width,
          height: rect.height,
          x: rect.left,
          y: rect.top,
          quality: quality,
          renderBackground: true,
        ),
        docState: targetPageName == state.pageName ? state : null,
      );
      if (!mounted || generation != _renderGeneration) return;
      final bytes = data == null
          ? null
          : Uint8List.fromList(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            );
      _viewerController.value = Matrix4.identity();
      setState(() {
        _loading = false;
        _renderedBytes = bytes;
        _renderedLogicalSize = rect.size;
      });
    } catch (e) {
      if (mounted && generation == _renderGeneration) {
        setState(() {
          _loading = false;
          _error = e.toString();
        });
      }
    }
  }

  Future<void> _insertSnapshotToCanvas() async {
    final bytes = _renderedBytes;
    if (bytes == null) return;
    final bloc = context.read<DocumentBloc>();
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final loc = AppLocalizations.of(context);
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final pixelW = frame.image.width.toDouble();
      final pixelH = frame.image.height.toDouble();
      frame.image.dispose();
      codec.dispose();

      final maxW = 480.0;
      final scale = pixelW > maxW ? maxW / pixelW : 1.0;
      final displayW = (_renderedLogicalSize?.width ?? pixelW).clamp(120.0, 600.0);
      final displayH = displayW * (pixelH / math.max(1.0, pixelW));
      final viewport = bloc.editorController.rendererCubit.state.cameraViewport;
      final center = viewport.toRect().center;
      final source = UriData.fromBytes(bytes, mimeType: 'image/png').toString();
      final element = ImageElement(
        id: createUniqueId(),
        source: source,
        position: math.Point<double>(
          center.dx - (displayW * scale) / 2,
          center.dy - (displayH * scale) / 2,
        ),
        width: displayW * scale,
        height: displayH * scale,
      );
      bloc.add(
        ElementsCreated(
          [element],
          pageName: state.pageName,
          layer: state.currentLayer,
        ),
      );
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(loc.splitReferenceInserted),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text('${loc.error}: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colorScheme = ColorScheme.of(context);
    return BlocBuilder<DocumentBloc, DocumentState>(
      buildWhen: (previous, current) =>
          previous.data != current.data || previous.pageName != current.pageName,
      builder: (context, state) {
        if (state is! DocumentLoadSuccess) return const SizedBox.shrink();
        final pages = state.data.getPagesWithNames();
        final resolvedPage = _resolvePageName(state);
        final currentIndex = pages.indexWhere((e) => e.$2 == resolvedPage);
        final safeIndex = currentIndex >= 0 ? currentIndex : 0;

        return Material(
          color: colorScheme.surfaceContainerLow,
          elevation: 2,
          child: Column(
            children: [
              Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainer,
                  border: Border(
                    bottom: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: Row(
                  children: [
                    const PhosphorIcon(
                      PhosphorIconsLight.columns,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: loc.previousPage,
                      icon: const PhosphorIcon(
                        PhosphorIconsLight.caretLeft,
                        size: 16,
                      ),
                      onPressed: safeIndex > 0
                          ? () => widget.controller.selectPage(
                              pages[safeIndex - 1].$2,
                            )
                          : null,
                    ),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          isDense: true,
                          value: pages.isNotEmpty
                              ? pages[safeIndex].$2
                              : null,
                          items: List.generate(pages.length, (i) {
                            final title = pages[i].$1.isEmpty
                                ? loc.pageIndex(i + 1)
                                : '${i + 1}. ${pages[i].$1}';
                            return DropdownMenuItem<String>(
                              value: pages[i].$2,
                              child: Text(
                                title,
                                overflow: TextOverflow.ellipsis,
                                style: TextTheme.of(context).labelMedium,
                              ),
                            );
                          }),
                          onChanged: (value) {
                            if (value != null) {
                              widget.controller.selectPage(value);
                            }
                          },
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: loc.nextPage,
                      icon: const PhosphorIcon(
                        PhosphorIconsLight.caretRight,
                        size: 16,
                      ),
                      onPressed: safeIndex + 1 < pages.length
                          ? () => widget.controller.selectPage(
                              pages[safeIndex + 1].$2,
                            )
                          : null,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: loc.refresh,
                      icon: const PhosphorIcon(
                        PhosphorIconsLight.arrowClockwise,
                        size: 16,
                      ),
                      onPressed: () => _renderSelectedPage(force: true),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: loc.insertReferenceSnapshot,
                      icon: const PhosphorIcon(
                        PhosphorIconsLight.imageSquare,
                        size: 16,
                      ),
                      onPressed: _renderedBytes != null
                          ? _insertSnapshotToCanvas
                          : null,
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      icon: const PhosphorIcon(PhosphorIconsLight.x, size: 16),
                      onPressed: () => widget.controller.setEnabled(false),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(_error!, textAlign: .center),
                        ),
                      )
                    : _renderedBytes == null
                    ? Center(child: Text(loc.none))
                    : InteractiveViewer(
                        transformationController: _viewerController,
                        minScale: 0.4,
                        maxScale: 5.0,
                        boundaryMargin: const EdgeInsets.all(120),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: colorScheme.outlineVariant,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Image.memory(
                                _renderedBytes!,
                                fit: BoxFit.contain,
                                gaplessPlayback: true,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
