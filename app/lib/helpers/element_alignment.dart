import 'dart:math' as math;

import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly/renderers/renderer.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

enum ElementAlignAction {
  alignLeft,
  alignCenterX,
  alignRight,
  alignTop,
  alignCenterY,
  alignBottom,
  distributeHorizontal,
  distributeVertical,
  matchMaxWidth,
  matchMaxHeight;

  bool get requiresThree =>
      this == .distributeHorizontal || this == .distributeVertical;

  PhosphorIconData icon() => switch (this) {
    .alignLeft => PhosphorIconsLight.alignLeftSimple,
    .alignCenterX => PhosphorIconsLight.alignCenterHorizontalSimple,
    .alignRight => PhosphorIconsLight.alignRightSimple,
    .alignTop => PhosphorIconsLight.alignTopSimple,
    .alignCenterY => PhosphorIconsLight.alignCenterVerticalSimple,
    .alignBottom => PhosphorIconsLight.alignBottomSimple,
    .distributeHorizontal => PhosphorIconsLight.arrowsHorizontal,
    .distributeVertical => PhosphorIconsLight.arrowsVertical,
    .matchMaxWidth => PhosphorIconsLight.arrowsOutLineHorizontal,
    .matchMaxHeight => PhosphorIconsLight.arrowsOutLineVertical,
  };

  String getLocalizedName(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return switch (this) {
      .alignLeft => loc.alignLeft,
      .alignCenterX => loc.alignCenterHorizontal,
      .alignRight => loc.alignRight,
      .alignTop => loc.alignTop,
      .alignCenterY => loc.alignCenterVertical,
      .alignBottom => loc.alignBottom,
      .distributeHorizontal => loc.distributeHorizontal,
      .distributeVertical => loc.distributeVertical,
      .matchMaxWidth => loc.matchMaxWidth,
      .matchMaxHeight => loc.matchMaxHeight,
    };
  }
}

Map<String, List<PadElement>> computeElementAlignment(
  List<Renderer<PadElement>> renderers,
  ElementAlignAction action,
) {
  final items = <({Renderer<PadElement> renderer, String id, Rect bounds})>[];
  for (final renderer in renderers) {
    final id = renderer.element.id;
    final bounds = renderer.expandedRect ?? renderer.rect;
    if (id == null || bounds == null || !bounds.isFinite) continue;
    items.add((renderer: renderer, id: id, bounds: bounds));
  }
  final minRequired = action.requiresThree ? 3 : 2;
  if (items.length < minRequired) return const {};

  var minLeft = double.infinity;
  var maxRight = -double.infinity;
  var minTop = double.infinity;
  var maxBottom = -double.infinity;
  var maxWidth = 0.0;
  var maxHeight = 0.0;
  for (final item in items) {
    minLeft = math.min(minLeft, item.bounds.left);
    maxRight = math.max(maxRight, item.bounds.right);
    minTop = math.min(minTop, item.bounds.top);
    maxBottom = math.max(maxBottom, item.bounds.bottom);
    maxWidth = math.max(maxWidth, item.bounds.width);
    maxHeight = math.max(maxHeight, item.bounds.height);
  }
  final centerX = (minLeft + maxRight) / 2;
  final centerY = (minTop + maxBottom) / 2;

  final changes = <String, List<PadElement>>{};

  void moveItem(
    ({Renderer<PadElement> renderer, String id, Rect bounds}) item,
    double dx,
    double dy,
  ) {
    if (dx.abs() < 1e-4 && dy.abs() < 1e-4) return;
    final transformed = item.renderer.transform(
      position: Offset(dx, dy),
      relative: true,
    );
    if (transformed != null) {
      changes[item.id] = [transformed.element];
    }
  }

  switch (action) {
    case .alignLeft:
      for (final item in items) {
        moveItem(item, minLeft - item.bounds.left, 0);
      }
    case .alignCenterX:
      for (final item in items) {
        moveItem(item, centerX - item.bounds.center.dx, 0);
      }
    case .alignRight:
      for (final item in items) {
        moveItem(item, maxRight - item.bounds.right, 0);
      }
    case .alignTop:
      for (final item in items) {
        moveItem(item, 0, minTop - item.bounds.top);
      }
    case .alignCenterY:
      for (final item in items) {
        moveItem(item, 0, centerY - item.bounds.center.dy);
      }
    case .alignBottom:
      for (final item in items) {
        moveItem(item, 0, maxBottom - item.bounds.bottom);
      }
    case .distributeHorizontal:
      final sorted = List.of(items)
        ..sort((a, b) => a.bounds.left.compareTo(b.bounds.left));
      final totalWidth = sorted.fold<double>(
        0,
        (sum, item) => sum + item.bounds.width,
      );
      final span = sorted.last.bounds.right - sorted.first.bounds.left;
      final gap = (span - totalWidth) / (sorted.length - 1);
      var cursor = sorted.first.bounds.right + gap;
      for (var i = 1; i < sorted.length - 1; i++) {
        final item = sorted[i];
        moveItem(item, cursor - item.bounds.left, 0);
        cursor += item.bounds.width + gap;
      }
    case .distributeVertical:
      final sorted = List.of(items)
        ..sort((a, b) => a.bounds.top.compareTo(b.bounds.top));
      final totalHeight = sorted.fold<double>(
        0,
        (sum, item) => sum + item.bounds.height,
      );
      final span = sorted.last.bounds.bottom - sorted.first.bounds.top;
      final gap = (span - totalHeight) / (sorted.length - 1);
      var cursor = sorted.first.bounds.bottom + gap;
      for (var i = 1; i < sorted.length - 1; i++) {
        final item = sorted[i];
        moveItem(item, 0, cursor - item.bounds.top);
        cursor += item.bounds.height + gap;
      }
    case .matchMaxWidth:
      if (maxWidth <= 1e-3) return const {};
      for (final item in items) {
        if (item.bounds.width <= 1e-3) continue;
        if ((maxWidth - item.bounds.width).abs() < 0.5) continue;
        final scaleX = maxWidth / item.bounds.width;
        final transformed = item.renderer.transform(
          scaleX: scaleX,
          scaleY: 1.0,
          center: item.bounds.center,
        );
        if (transformed != null) {
          changes[item.id] = [transformed.element];
        }
      }
    case .matchMaxHeight:
      if (maxHeight <= 1e-3) return const {};
      for (final item in items) {
        if (item.bounds.height <= 1e-3) continue;
        if ((maxHeight - item.bounds.height).abs() < 0.5) continue;
        final scaleY = maxHeight / item.bounds.height;
        final transformed = item.renderer.transform(
          scaleX: 1.0,
          scaleY: scaleY,
          center: item.bounds.center,
        );
        if (transformed != null) {
          changes[item.id] = [transformed.element];
        }
      }
  }
  return changes;
}

bool applyElementAlignment(
  DocumentBloc bloc,
  List<Renderer<PadElement>> renderers,
  ElementAlignAction action,
) {
  final changes = computeElementAlignment(renderers, action);
  if (changes.isEmpty) return false;
  bloc.add(ElementsChanged(changes, pageName: bloc.state.pageName));
  return true;
}
