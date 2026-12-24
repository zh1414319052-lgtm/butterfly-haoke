part of 'handler.dart';

class SpacerHandler extends Handler<SpacerTool> {
  Offset? _startPosition;
  Set<Renderer<PadElement>>? _renderers;
  double _spacing = 0.0;
  double _rotation = 0;
  bool _collapseMode = false;
  double? _maxCollapseDistance;

  double get _effectiveSpacing {
    if (!_collapseMode) return _spacing;
    if (_spacing >= 0) return 0.0;
    final maxCollapse = _maxCollapseDistance;
    if (maxCollapse != null) {
      return -min(_spacing.abs(), maxCollapse);
    }
    return _spacing;
  }

  Offset get _movement =>
      (data.axis == .horizontal
              ? Offset(_effectiveSpacing, 0)
              : Offset(0, _effectiveSpacing))
          .rotate(Offset.zero, -_rotation);

  SpacerHandler(super.data);

  @override
  PreferredSizeWidget? getToolbar(DocumentBloc bloc) => _SpacerModeToolbar(
    collapseMode: _collapseMode,
    horizontal: data.axis == .horizontal,
    onModeChanged: (collapse) {
      if (_collapseMode == collapse) return;
      _collapseMode = collapse;
      bloc.refreshToolbar();
    },
  );

  @override
  List<Renderer> createForegrounds(
    EditorController editorController,
    NoteData document,
    DocumentPage page,
    DocumentInfo info, [
    Area? currentArea,
  ]) => [
    if (_startPosition != null)
      SpacerRenderer(
        _startPosition!,
        _movement,
        collapseMode: _collapseMode,
      ),
    ...?_renderers?.map((e) => e.transform(position: _movement) ?? e),
  ];

  @override
  Map<String, RendererState> get rendererStates => Map.fromEntries(
    _renderers?.map((e) => MapEntry(e.id, RendererState.hidden)) ?? [],
  );

  Rect? _lastRect;

  Future<void>? _pendingRefresh;

  void _computeCollapseLimit(EventContext context) {
    _maxCollapseDistance = null;
    if (!_collapseMode) return;
    final start = _startPosition;
    final moved = _renderers;
    if (start == null || moved == null || moved.isEmpty) return;
    final movedIds = moved.map((e) => e.id).toSet();
    final isHorizontal = data.axis == .horizontal;
    double? maxBeforeEdge;
    double? minMovedEdge;

    for (final renderer in context.getEditorController().rendererCubit.renderers) {
      final rect = renderer.expandedRect;
      if (rect == null) continue;
      double minAxis = double.infinity;
      double maxAxis = -double.infinity;
      for (final point in rect.toPolygon()) {
        final aligned = point.rotate(start, _rotation);
        final v = isHorizontal ? aligned.dx : aligned.dy;
        if (v < minAxis) minAxis = v;
        if (v > maxAxis) maxAxis = v;
      }
      if (movedIds.contains(renderer.id)) {
        minMovedEdge = minMovedEdge == null ? minAxis : min(minMovedEdge, minAxis);
      } else {
        final startCoord = isHorizontal ? start.dx : start.dy;
        if (maxAxis <= startCoord + 1) {
          maxBeforeEdge = maxBeforeEdge == null
              ? maxAxis
              : max(maxBeforeEdge, maxAxis);
        }
      }
    }

    if (maxBeforeEdge != null && minMovedEdge != null) {
      final gap = minMovedEdge - maxBeforeEdge - 4.0;
      _maxCollapseDistance = max(0.0, gap);
    }
  }

  Future<void> _refreshRenderers(EventContext context) {
    final rect = _getRect(context);
    if (rect == _lastRect) return _pendingRefresh ?? Future.value();
    _lastRect = rect;
    if (rect == null) {
      _renderers = null;
      _maxCollapseDistance = null;
      return Future.value();
    }
    final locks = context.getViewState().locks;
    return _pendingRefresh = context
        .getDocumentBloc()
        .rayCastRect(
          rect,
          rotation: -_rotation * 180 / pi,
          useCollection: locks.lockCollection,
          useLayer: locks.lockLayer,
        )
        .then((renderers) {
          if (rect == _lastRect) {
            _renderers = renderers;
            _computeCollapseLimit(context);
          }
        });
  }

  @override
  bool onScaleStart(ScaleStartDetails details, EventContext context) {
    final transform = context.getCameraTransform();
    _startPosition = transform.localToGlobal(details.localFocalPoint);
    _rotation = transform.rotation;
    _spacing = 0;
    _renderers = null;
    _maxCollapseDistance = null;
    _lastRect = null;
    _pendingRefresh = null;
    context.refresh();
    return true;
  }

  @override
  void onScaleUpdate(ScaleUpdateDetails details, EventContext context) {
    if (details.pointerCount > 1) return;
    final transform = context.getCameraTransform();
    final globalPos = transform.localToGlobal(details.localFocalPoint);
    final start = _startPosition;
    if (start == null) return;
    final delta = (globalPos - start).rotate(Offset.zero, _rotation);
    _spacing = data.axis == .horizontal ? delta.dx : delta.dy;
    final perpendicular = data.axis == .horizontal
        ? Offset(0, delta.dy)
        : Offset(delta.dx, 0);
    _startPosition = start + perpendicular.rotate(Offset.zero, -_rotation);
    _refreshRenderers(context).whenComplete(context.refreshForegrounds);
  }

  @override
  Future<void> onScaleEnd(ScaleEndDetails details, EventContext context) async {
    if (_startPosition == null) return;
    await _refreshRenderers(context);
    final movement = _movement;
    final elements = movement == Offset.zero
        ? <String, List<PadElement>>{}
        : Map<String, List<PadElement>>.fromEntries(
            _renderers
                    ?.map((e) {
                      final id = e.element.id;
                      if (id == null) return null;
                      return MapEntry(id, [
                        e.transform(position: movement)?.element ?? e.element,
                      ]);
                    })
                    .nonNulls
                    .toList() ??
                [],
          );
    _startPosition = null;
    _spacing = 0.0;
    _renderers = null;
    _maxCollapseDistance = null;
    _lastRect = null;
    _pendingRefresh = null;
    await context.refresh();
    if (elements.isNotEmpty) {
      context.getDocumentBloc().add(
        ElementsChanged(elements, pageName: context.getState()?.pageName),
      );
    }
  }

  Rect? _getRect(EventContext context) {
    final start = _startPosition;
    if (start == null || _spacing == 0) return null;
    if (_collapseMode && _spacing > 0) return null;
    // Bound the half-plane in viewport-aligned axes before rotating it back.
    // This keeps distant content eligible without rotating infinite corners.
    Rect? bounds;
    for (final renderer
        in context.getEditorController().rendererCubit.renderers) {
      final rect = renderer.expandedRect;
      if (rect == null) continue;
      for (final point in rect.toPolygon()) {
        final aligned = point.rotate(start, _rotation);
        final pointRect = Rect.fromPoints(aligned, aligned);
        bounds = bounds?.expandToInclude(pointRect) ?? pointRect;
      }
    }
    if (bounds == null) return null;
    final selectTrailingHalf = _collapseMode ? true : _spacing > 0;
    final halfPlane = data.axis == .horizontal
        ? Rect.fromLTRB(
            selectTrailingHalf ? start.dx : -double.infinity,
            -double.infinity,
            selectTrailingHalf ? double.infinity : start.dx,
            double.infinity,
          )
        : Rect.fromLTRB(
            -double.infinity,
            selectTrailingHalf ? start.dy : -double.infinity,
            double.infinity,
            selectTrailingHalf ? double.infinity : start.dy,
          );
    final rect = bounds.inflate(1).intersect(halfPlane);
    if (rect.isEmpty) return null;
    return rect.shift(rect.center.rotate(start, -_rotation) - rect.center);
  }
}

class _SpacerModeToolbar extends StatelessWidget implements PreferredSizeWidget {
  final bool collapseMode;
  final bool horizontal;
  final ValueChanged<bool> onModeChanged;

  const _SpacerModeToolbar({
    required this.collapseMode,
    required this.horizontal,
    required this.onModeChanged,
  });

  @override
  Size get preferredSize => const Size.fromHeight(50);

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment<bool>(
              value: false,
              icon: PhosphorIcon(
                horizontal
                    ? PhosphorIconsLight.arrowsOutLineHorizontal
                    : PhosphorIconsLight.arrowsOutLineVertical,
                size: 18,
              ),
              label: Text(loc.spacerExpandMode),
            ),
            ButtonSegment<bool>(
              value: true,
              icon: PhosphorIcon(
                horizontal
                    ? PhosphorIconsLight.arrowsInLineHorizontal
                    : PhosphorIconsLight.arrowsInLineVertical,
                size: 18,
              ),
              label: Text(loc.spacerCollapseMode),
            ),
          ],
          selected: {collapseMode},
          onSelectionChanged: (sel) {
            if (sel.isNotEmpty) onModeChanged(sel.first);
          },
        ),
      ),
    );
  }
}

class SpacerRenderer extends Renderer {
  final Offset startPosition;
  final Offset movement;
  final bool collapseMode;

  SpacerRenderer(
    this.startPosition,
    this.movement, {
    this.collapseMode = false,
  }) : super(null);

  @override
  void build(
    Canvas canvas,
    Size size,
    NoteData document,
    DocumentPage page,
    DocumentInfo info,
    CameraTransform transform, [
    ColorScheme? colorScheme,
    bool foreground = false,
  ]) {
    final paint = Paint()
      ..color = collapseMode
          ? (colorScheme?.tertiary ?? Colors.deepOrange)
          : (colorScheme?.primary ?? Colors.black)
      ..strokeWidth = 4 / transform.size
      ..style = PaintingStyle.stroke;
    canvas.drawLine(startPosition, startPosition + movement, paint);
    final end = startPosition + movement;
    final radius = 6 / transform.size;
    canvas.drawCircle(startPosition, radius * 0.7, paint);
    canvas.drawCircle(
      end,
      radius,
      Paint()
        ..color = paint.color
        ..style = PaintingStyle.fill,
    );
  }
}
