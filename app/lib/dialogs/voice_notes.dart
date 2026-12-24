import 'dart:async';

import 'package:butterfly/bloc/document_bloc.dart';
import 'package:butterfly/cubits/editor_controller.dart';
import 'package:butterfly/cubits/transform.dart';
import 'package:butterfly/dialogs/delete.dart';
import 'package:butterfly/services/voice_note.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

/// Opens the canvas-anchored offline voice notes dialog for the active document.
Future<void> showVoiceNotesDialog(
  BuildContext context, {
  DocumentBloc? bloc,
  EditorController? editorController,
}) {
  final resolvedBloc = bloc ?? context.read<DocumentBloc>();
  final resolvedController =
      editorController ?? context.read<EditorController>();
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: resolvedBloc),
        BlocProvider.value(value: resolvedController.transformCubit),
      ],
      child: RepositoryProvider.value(
        value: resolvedController,
        child: const _VoiceNotesDialog(),
      ),
    ),
  );
}

class _VoiceNotesDialog extends StatefulWidget {
  const _VoiceNotesDialog();

  @override
  State<_VoiceNotesDialog> createState() => _VoiceNotesDialogState();
}

class _VoiceNotesDialogState extends State<_VoiceNotesDialog> {
  bool _recording = false;
  int _recordingElapsedMs = 0;
  DateTime? _recordingStartedAt;
  Timer? _recordTimer;

  String? _playingNoteId;
  bool _paused = false;
  int _playbackPositionMs = 0;
  int _playbackDurationMs = 0;
  Timer? _playbackTimer;

  bool _showAllPages = false;
  String? _statusError;

  @override
  void dispose() {
    _recordTimer?.cancel();
    _playbackTimer?.cancel();
    if (_recording) {
      unawaited(VoiceNoteChannel.cancelRecording());
    }
    if (_playingNoteId != null) {
      unawaited(VoiceNoteChannel.stopPlayback());
    }
    super.dispose();
  }

  Future<void> _startRecording() async {
    final loc = AppLocalizations.of(context);
    if (!VoiceNoteChannel.isSupported) {
      setState(() => _statusError = loc.voiceNoteAndroidOnly);
      return;
    }
    await _stopPlayback();
    setState(() => _statusError = null);
    try {
      await VoiceNoteChannel.startRecording();
      if (!mounted) {
        await VoiceNoteChannel.cancelRecording();
        return;
      }
      setState(() {
        _recording = true;
        _recordingElapsedMs = 0;
        _recordingStartedAt = DateTime.now();
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (!mounted || !_recording || _recordingStartedAt == null) return;
        setState(() {
          _recordingElapsedMs = DateTime.now()
              .difference(_recordingStartedAt!)
              .inMilliseconds;
        });
      });
    } on PlatformException catch (e) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _statusError = e.code == 'PERMISSION_DENIED'
            ? loc.voiceNotePermissionDenied
            : '${loc.error}: ${e.message ?? e.code}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _statusError = '${loc.error}: $e';
      });
    }
  }

  Future<void> _stopAndSaveRecording() async {
    final loc = AppLocalizations.of(context);
    _recordTimer?.cancel();
    _recordTimer = null;
    try {
      final recorded = await VoiceNoteChannel.stopRecording();
      if (!mounted) return;
      setState(() {
        _recording = false;
        _recordingStartedAt = null;
      });
      if (recorded == null || recorded.bytes.isEmpty) {
        setState(() => _statusError = loc.error);
        return;
      }
      final bloc = context.read<DocumentBloc>();
      final state = bloc.state;
      if (state is! DocumentLoadSuccess) return;
      final existing = VoiceNoteStorage.readAll(state.data);
      final transform = context.read<TransformCubit>().state;
      final id = createUniqueId();
      final note = VoiceNoteAnchor(
        id: id,
        pageName: state.pageName,
        title: loc.voiceNoteDefaultTitle(existing.length + 1),
        assetPath: 'audio/voice_$id.m4a',
        durationMs: recorded.durationMs > 0
            ? recorded.durationMs
            : _recordingElapsedMs,
        x: transform.position.dx,
        y: transform.position.dy,
        createdAt: DateTime.now().toUtc(),
      );
      VoiceNoteStorage.addNote(bloc, note, recorded.bytes);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(loc.voiceNoteSaved),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _recording = false;
        _statusError = '${loc.error}: $e';
      });
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    _recordTimer = null;
    await VoiceNoteChannel.cancelRecording();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordingElapsedMs = 0;
      _recordingStartedAt = null;
    });
  }

  Future<void> _togglePlayback(
    DocumentLoadSuccess state,
    VoiceNoteAnchor note,
  ) async {
    final loc = AppLocalizations.of(context);
    if (!VoiceNoteChannel.isSupported) {
      setState(() => _statusError = loc.voiceNoteAndroidOnly);
      return;
    }
    if (_recording) return;
    setState(() => _statusError = null);

    if (_playingNoteId == note.id) {
      if (_paused) {
        await VoiceNoteChannel.resumePlayback();
        if (mounted) setState(() => _paused = false);
      } else {
        await VoiceNoteChannel.pausePlayback();
        if (mounted) setState(() => _paused = true);
      }
      return;
    }

    await _stopPlayback();
    final bytes = state.data.getAsset(note.assetPath);
    if (bytes == null || bytes.isEmpty) {
      setState(() => _statusError = loc.voiceNoteMissingAudio);
      return;
    }
    try {
      final duration = await VoiceNoteChannel.playBytes(bytes, note.id);
      if (!mounted) {
        await VoiceNoteChannel.stopPlayback();
        return;
      }
      setState(() {
        _playingNoteId = note.id;
        _paused = false;
        _playbackPositionMs = 0;
        _playbackDurationMs = duration > 0 ? duration : note.durationMs;
      });
      _playbackTimer?.cancel();
      _playbackTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) async {
          if (!mounted || _playingNoteId == null) return;
          if (_paused) return;
          final playback = await VoiceNoteChannel.getPlaybackState();
          if (!mounted || _playingNoteId == null) return;
          if (!playback.playing) {
            setState(() {
              _playingNoteId = null;
              _paused = false;
              _playbackPositionMs = 0;
            });
            _playbackTimer?.cancel();
            _playbackTimer = null;
          } else {
            setState(() {
              _playbackPositionMs = playback.positionMs;
              if (playback.durationMs > 0) {
                _playbackDurationMs = playback.durationMs;
              }
            });
          }
        },
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _statusError = '${loc.error}: $e');
    }
  }

  Future<void> _stopPlayback() async {
    _playbackTimer?.cancel();
    _playbackTimer = null;
    await VoiceNoteChannel.stopPlayback();
    if (mounted) {
      setState(() {
        _playingNoteId = null;
        _paused = false;
        _playbackPositionMs = 0;
        _playbackDurationMs = 0;
      });
    }
  }

  void _jumpToAnchor(DocumentBloc bloc, DocumentLoadSuccess state, VoiceNoteAnchor note) {
    if (note.pageName.isNotEmpty && note.pageName != state.pageName) {
      bloc.add(PageChanged(note.pageName));
    }
    context.read<TransformCubit>().teleport(Offset(note.x, note.y));
    bloc.delayedBake();
    Navigator.of(context).pop();
  }

  Future<void> _renameNote(DocumentBloc bloc, VoiceNoteAnchor note) async {
    final loc = AppLocalizations.of(context);
    final controller = TextEditingController(text: note.title);
    final nextTitle = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(loc.rename),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(filled: true, labelText: loc.voiceNotes),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(MaterialLocalizations.of(dialogContext).okButtonLabel),
          ),
        ],
      ),
    );
    controller.dispose();
    if (nextTitle == null || nextTitle.isEmpty) return;
    VoiceNoteStorage.renameNote(bloc, note.id, nextTitle);
  }

  Future<void> _deleteNote(DocumentBloc bloc, VoiceNoteAnchor note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => const DeleteDialog(),
    );
    if (confirmed != true || !mounted) return;
    if (_playingNoteId == note.id) {
      await _stopPlayback();
    }
    VoiceNoteStorage.deleteNote(bloc, note);
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colorScheme = ColorScheme.of(context);
    final bloc = context.read<DocumentBloc>();

    return BlocBuilder<DocumentBloc, DocumentState>(
      builder: (context, state) {
        if (state is! DocumentLoadSuccess) return const SizedBox.shrink();
        final allNotes = VoiceNoteStorage.readAll(state.data);
        final visibleNotes = _showAllPages
            ? allNotes
            : allNotes.where((n) => n.pageName == state.pageName).toList();

        return AlertDialog(
          title: Row(
            spacing: 8,
            children: [
              const PhosphorIcon(PhosphorIconsLight.microphone),
              Expanded(child: Text(loc.voiceNotes)),
              FilterChip(
                label: Text(loc.pages),
                selected: _showAllPages,
                onSelected: (v) => setState(() => _showAllPages = v),
              ),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .stretch,
              children: [
                Text(
                  loc.voiceNotesDescription,
                  style: TextTheme.of(context).bodySmall,
                ),
                const SizedBox(height: 12),
                Card.filled(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: _recording
                        ? Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: colorScheme.error,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${loc.voiceNoteRecording} ${formatVoiceDuration(_recordingElapsedMs)}',
                                  style: TextTheme.of(context).titleSmall,
                                ),
                              ),
                              TextButton(
                                onPressed: _cancelRecording,
                                child: Text(
                                  MaterialLocalizations.of(
                                    context,
                                  ).cancelButtonLabel,
                                ),
                              ),
                              const SizedBox(width: 4),
                              FilledButton.icon(
                                onPressed: _stopAndSaveRecording,
                                icon: const PhosphorIcon(
                                  PhosphorIconsFill.stop,
                                  size: 16,
                                ),
                                label: Text(loc.save),
                              ),
                            ],
                          )
                        : FilledButton.icon(
                            onPressed: _startRecording,
                            icon: const PhosphorIcon(
                              PhosphorIconsLight.microphone,
                            ),
                            label: Text(loc.voiceNoteStartRecord),
                          ),
                  ),
                ),
                if (_statusError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _statusError!,
                    style: TextTheme.of(context).bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                const Divider(),
                if (visibleNotes.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        loc.voiceNotesEmpty,
                        style: TextTheme.of(context).bodyMedium,
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: visibleNotes.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final note = visibleNotes[index];
                        final isPlayingThis = _playingNoteId == note.id;
                        final progress =
                            isPlayingThis && _playbackDurationMs > 0
                            ? (_playbackPositionMs / _playbackDurationMs).clamp(
                                0.0,
                                1.0,
                              )
                            : 0.0;
                        return Column(
                          mainAxisSize: .min,
                          children: [
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              leading: IconButton.filledTonal(
                                icon: PhosphorIcon(
                                  isPlayingThis && !_paused
                                      ? PhosphorIconsFill.pause
                                      : PhosphorIconsFill.play,
                                  size: 18,
                                ),
                                onPressed: () => _togglePlayback(state, note),
                              ),
                              title: Text(
                                note.title.isEmpty
                                    ? loc.voiceNoteDefaultTitle(index + 1)
                                    : note.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                isPlayingThis
                                    ? '${formatVoiceDuration(_playbackPositionMs)} / ${formatVoiceDuration(_playbackDurationMs)}'
                                    : '${formatVoiceDuration(note.durationMs)} · (${note.x.round()}, ${note.y.round()})',
                                style: TextTheme.of(context).bodySmall,
                              ),
                              trailing: Row(
                                mainAxisSize: .min,
                                children: [
                                  IconButton(
                                    tooltip: loc.voiceNoteJumpToAnchor,
                                    icon: const PhosphorIcon(
                                      PhosphorIconsLight.mapPin,
                                      size: 18,
                                    ),
                                    onPressed: () =>
                                        _jumpToAnchor(bloc, state, note),
                                  ),
                                  IconButton(
                                    tooltip: loc.rename,
                                    icon: const PhosphorIcon(
                                      PhosphorIconsLight.pencilSimple,
                                      size: 18,
                                    ),
                                    onPressed: () => _renameNote(bloc, note),
                                  ),
                                  IconButton(
                                    tooltip: loc.delete,
                                    icon: const PhosphorIcon(
                                      PhosphorIconsLight.trash,
                                      size: 18,
                                    ),
                                    onPressed: () => _deleteNote(bloc, note),
                                  ),
                                ],
                              ),
                            ),
                            if (isPlayingThis)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: LinearProgressIndicator(value: progress),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            if (_playingNoteId != null)
              TextButton.icon(
                onPressed: _stopPlayback,
                icon: const PhosphorIcon(PhosphorIconsLight.stop, size: 16),
                label: Text(loc.voiceNoteStopPlayback),
              ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        );
      },
    );
  }
}
