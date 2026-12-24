import 'dart:convert';
import 'dart:io';

import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

const kVoiceNotesIndexAsset = 'audio/voice_notes.json';

class VoiceNoteAnchor {
  final String id;
  final String pageName;
  final String title;
  final String assetPath;
  final int durationMs;
  final double x;
  final double y;
  final DateTime createdAt;

  const VoiceNoteAnchor({
    required this.id,
    required this.pageName,
    required this.title,
    required this.assetPath,
    required this.durationMs,
    required this.x,
    required this.y,
    required this.createdAt,
  });

  VoiceNoteAnchor copyWith({
    String? title,
    double? x,
    double? y,
  }) => VoiceNoteAnchor(
    id: id,
    pageName: pageName,
    title: title ?? this.title,
    assetPath: assetPath,
    durationMs: durationMs,
    x: x ?? this.x,
    y: y ?? this.y,
    createdAt: createdAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'pageName': pageName,
    'title': title,
    'assetPath': assetPath,
    'durationMs': durationMs,
    'x': x,
    'y': y,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  factory VoiceNoteAnchor.fromJson(Map<String, dynamic> json) {
    return VoiceNoteAnchor(
      id: (json['id'] as String?) ?? createUniqueId(),
      pageName: (json['pageName'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      assetPath: (json['assetPath'] as String?) ?? '',
      durationMs: (json['durationMs'] as num?)?.toInt() ?? 0,
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now().toUtc(),
    );
  }
}

class VoiceNoteStorage {
  static List<VoiceNoteAnchor> readAll(NoteData data) {
    final raw = data.getAsset(kVoiceNotesIndexAsset);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(utf8.decode(raw));
      if (decoded is! List) return const [];
      final items = <VoiceNoteAnchor>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          items.add(VoiceNoteAnchor.fromJson(item));
        } else if (item is Map) {
          items.add(VoiceNoteAnchor.fromJson(item.cast<String, dynamic>()));
        }
      }
      return items;
    } catch (_) {
      return const [];
    }
  }

  static Uint8List _encodeIndex(List<VoiceNoteAnchor> notes) {
    return Uint8List.fromList(
      utf8.encode(jsonEncode(notes.map((e) => e.toJson()).toList())),
    );
  }

  static void addNote(
    DocumentBloc bloc,
    VoiceNoteAnchor note,
    Uint8List audioBytes,
  ) {
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final list = [...readAll(state.data), note];
    bloc.updateCustomAssets(
      set: {
        note.assetPath: audioBytes,
        kVoiceNotesIndexAsset: _encodeIndex(list),
      },
    );
  }

  static void renameNote(DocumentBloc bloc, String id, String newTitle) {
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final list = readAll(state.data)
        .map((n) => n.id == id ? n.copyWith(title: newTitle) : n)
        .toList();
    bloc.updateCustomAssets(set: {kVoiceNotesIndexAsset: _encodeIndex(list)});
  }

  static void deleteNote(DocumentBloc bloc, VoiceNoteAnchor note) {
    final state = bloc.state;
    if (state is! DocumentLoadSuccess) return;
    final list = readAll(state.data).where((n) => n.id != note.id).toList();
    bloc.updateCustomAssets(
      set: {kVoiceNotesIndexAsset: _encodeIndex(list)},
      remove: note.assetPath.isNotEmpty ? [note.assetPath] : const [],
    );
  }
}

class VoiceNotePlaybackState {
  final bool playing;
  final int positionMs;
  final int durationMs;

  const VoiceNotePlaybackState({
    this.playing = false,
    this.positionMs = 0,
    this.durationMs = 0,
  });
}

class VoiceNoteChannel {
  static const _channel = MethodChannel('linwood.dev/butterfly');

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> startRecording() async {
    await _channel.invokeMethod('startVoiceRecording');
  }

  static Future<({Uint8List bytes, int durationMs})?> stopRecording() async {
    final result = await _channel.invokeMapMethod<String, dynamic>(
      'stopVoiceRecording',
    );
    if (result == null) return null;
    final path = result['path'] as String?;
    final durationMs = (result['durationMs'] as num?)?.toInt() ?? 0;
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    try {
      await file.delete();
    } catch (_) {}
    return (bytes: bytes, durationMs: durationMs);
  }

  static Future<void> cancelRecording() async {
    try {
      await _channel.invokeMethod('cancelVoiceRecording');
    } catch (_) {}
  }

  static Future<int> playBytes(Uint8List bytes, String noteId) async {
    final dir = await getTemporaryDirectory();
    final safeId = noteId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File('${dir.path}/voice_play_$safeId.m4a');
    await file.writeAsBytes(bytes, flush: true);
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'playVoiceNote',
      {'path': file.path},
    );
    return (res?['durationMs'] as num?)?.toInt() ?? 0;
  }

  static Future<void> pausePlayback() async {
    try {
      await _channel.invokeMethod('pauseVoiceNote');
    } catch (_) {}
  }

  static Future<void> resumePlayback() async {
    try {
      await _channel.invokeMethod('resumeVoiceNote');
    } catch (_) {}
  }

  static Future<void> stopPlayback() async {
    try {
      await _channel.invokeMethod('stopVoiceNote');
    } catch (_) {}
  }

  static Future<VoiceNotePlaybackState> getPlaybackState() async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'getVoicePlaybackState',
      );
      if (res == null) return const VoiceNotePlaybackState();
      return VoiceNotePlaybackState(
        playing: (res['playing'] as bool?) ?? false,
        positionMs: (res['positionMs'] as num?)?.toInt() ?? 0,
        durationMs: (res['durationMs'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return const VoiceNotePlaybackState();
    }
  }
}

String formatVoiceDuration(int durationMs) {
  final totalSeconds = (durationMs / 1000).round().clamp(0, 359999);
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
