import 'dart:math';
import 'dart:typed_data';

import 'package:butterfly/api/save.dart';
import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:flutter/foundation.dart';
import 'package:lw_sysapi/lw_sysapi.dart';
import 'package:material_leap/material_leap.dart';
import 'package:material_ui/material_ui.dart';

/// Renders the given canvas [rect] to PNG bytes for quick clipboard copy or sharing.
Future<Uint8List?> renderSelectionPng(
  DocumentBloc bloc,
  DocumentLoadSuccess state,
  Rect rect, {
  bool includeBackground = false,
  double quality = 2.5,
}) async {
  if (rect.isEmpty) return null;
  final padding = max(8.0, min(rect.width, rect.height) * 0.04);
  final padded = rect.inflate(padding);
  final width = max(1.0, padded.width);
  final height = max(1.0, padded.height);
  // Cap maximum rendered dimension to avoid excessive memory usage on huge selections.
  final maxEdge = max(width, height);
  final effectiveQuality = maxEdge * quality > 3072.0
      ? (3072.0 / maxEdge).clamp(0.5, quality)
      : quality;
  final data = await bloc.editorController.rendererCubit.render(
    bloc.editorController,
    state.data,
    state.page,
    state.info,
    ImageExportOptions(
      width: width,
      height: height,
      x: padded.left,
      y: padded.top,
      quality: effectiveQuality,
      renderBackground: includeBackground,
    ),
    docState: state,
  );
  if (data == null) return null;
  return Uint8List.fromList(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
}

Future<void> copySelectionAsPng(
  BuildContext context,
  DocumentBloc bloc,
  DocumentLoadSuccess state,
  ClipboardManager clipboardManager,
  Rect rect, {
  bool includeBackground = false,
}) async {
  final loc = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final bytes = await renderSelectionPng(
      bloc,
      state,
      rect,
      includeBackground: includeBackground,
    );
    if (bytes == null) {
      messenger?.showSnackBar(SnackBar(content: Text(loc.error)));
      return;
    }
    final ok = await writeClipboardData(
      clipboardManager,
      AssetFileType.image,
      bytes,
    );
    messenger?.showSnackBar(
      SnackBar(content: Text(ok ? loc.copiedSelectionImage : loc.error)),
    );
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text('${loc.error}: $e')));
  }
}

Future<void> shareSelectionAsPng(
  BuildContext context,
  DocumentBloc bloc,
  DocumentLoadSuccess state,
  Rect rect, {
  bool includeBackground = false,
}) async {
  final loc = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.maybeOf(context);
  try {
    final bytes = await renderSelectionPng(
      bloc,
      state,
      rect,
      includeBackground: includeBackground,
    );
    if (bytes == null || !context.mounted) {
      messenger?.showSnackBar(SnackBar(content: Text(loc.error)));
      return;
    }
    final safeName = sanitizeExportFileName(
      '${state.metadata.name}_selection',
    );
    await exportFile(
      context: context,
      bytes: bytes,
      mimeType: 'image/png',
      uniformTypeIdentifier: 'public.png',
      fileName: '$safeName.png',
      share: !kIsWeb,
      label: loc.shareSelectionImage,
    );
  } catch (e) {
    messenger?.showSnackBar(SnackBar(content: Text('${loc.error}: $e')));
  }
}
