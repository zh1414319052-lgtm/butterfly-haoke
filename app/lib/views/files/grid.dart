import 'dart:typed_data';

import 'package:butterfly/api/file_system.dart';
import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:butterfly/views/files/list.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:lw_file_system/lw_file_system.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:butterfly/widgets/file_name_display.dart';

class FileEntityGridItem extends StatelessWidget {
  static const width = 160.0;
  static const height = 192.0;

  final String? modifiedText, createdText;
  final bool active, editable, collapsed;
  final bool? selected;
  final Widget actionButton;
  final PhosphorIconData icon;
  final VoidCallback onTap, onDelete;
  final ValueChanged<bool> onEdit, onSelectedChanged;
  final Future<void> Function(String) onRename;
  final Uint8List? thumbnail;
  final FileSystemEntity<NoteFile> entity;
  final TextEditingController nameController;

  const FileEntityGridItem({
    super.key,
    this.createdText,
    this.modifiedText,
    this.selected = false,
    this.active = false,
    this.editable = false,
    this.collapsed = false,
    required this.actionButton,
    required this.icon,
    required this.onTap,
    required this.onDelete,
    required this.onEdit,
    required this.onRename,
    required this.onSelectedChanged,
    this.thumbnail,
    required this.entity,
    required this.nameController,
  });

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    final highlighted = active || selected == true;
    final fileSystem = context.read<ButterflyFileSystem>();
    final settingsCubit = fileSystem.settingsCubit;
    final remote = settingsCubit.getRemote(entity.location.remote);
    final isFolder = entity is FileSystemDirectory;
    final leading = Center(
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: isFolder ? palette.accentChipBg : palette.sageSoft,
          borderRadius: const BorderRadius.all(Radius.circular(14)),
        ),
        child: Center(
          child: PhosphorIcon(
            isFolder ? PhosphorIconsFill.folder : icon,
            color: isFolder ? palette.accentText : palette.sageText,
            size: 26,
          ),
        ),
      ),
    );
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: highlighted ? palette.accentSoft : palette.cardSurface,
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        border: Border.all(
          color: active ? palette.accent : palette.cardRim,
          width: active ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: .hardEdge,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          highlightColor: active ? palette.accentSoft : null,
          child: SizedBox(
            width: width,
            height: height,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                Stack(
                  children: [
                    Center(
                      child: Container(
                        height: 96,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: isFolder
                              ? Colors.transparent
                              : (palette.brightness == Brightness.dark
                                    ? const Color(0xFF191B22)
                                    : const Color(0xFFFFFEFA)),
                          border: isFolder
                              ? null
                              : Border(
                                  bottom: BorderSide(color: palette.hairline),
                                ),
                        ),
                        padding: thumbnail != null
                            ? EdgeInsets.zero
                            : const EdgeInsets.only(top: 10),
                        child: thumbnail != null
                            ? Image.memory(
                                thumbnail!,
                                fit: .cover,
                                gaplessPlayback: true,
                                cacheHeight: kThumbnailHeight,
                                cacheWidth: kThumbnailWidth,
                                errorBuilder: (context, error, stackTrace) =>
                                    leading,
                              )
                            : leading,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: actionButton,
                    ),
                    if (remote is RemoteStorage)
                      Align(
                        alignment: AlignmentDirectional.bottomStart,
                        child: FileSyncStatusButton(
                          remote: remote,
                          location: entity.location,
                          directory: entity is FileSystemDirectory,
                        ),
                      ),
                    if (selected != null)
                      Align(
                        alignment: AlignmentDirectional.topStart,
                        child: Checkbox(
                          value: selected,
                          onChanged: (value) =>
                              onSelectedChanged(value ?? false),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 10,
                    ),
                    child: Column(
                      mainAxisAlignment: .end,
                      crossAxisAlignment: .stretch,
                      children: [
                        SizedBox(
                          height: 16,
                          child: modifiedText != null
                              ? Tooltip(
                                  message: AppLocalizations.of(
                                    context,
                                  ).modified,
                                  child: Row(
                                    children: [
                                      PhosphorIcon(
                                        PhosphorIconsLight
                                            .clockCounterClockwise,
                                        size: 11,
                                        color: palette.inkMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          modifiedText!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: palette.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : null,
                        ),
                        SizedBox(
                          height: 16,
                          child: createdText != null
                              ? Tooltip(
                                  message: AppLocalizations.of(context).created,
                                  child: Row(
                                    children: [
                                      PhosphorIcon(
                                        PhosphorIconsLight.plus,
                                        size: 11,
                                        color: palette.inkMuted,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          createdText!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: palette.inkMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          height: 32,
                          child: editable
                              ? ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    maxWidth: 200,
                                  ),
                                  child: TextField(
                                    controller: nameController,
                                    autofocus: true,
                                    style: TextTheme.of(context).labelLarge,
                                    onSubmitted: onRename,
                                    decoration: InputDecoration(
                                      filled: true,
                                      hintText: AppLocalizations.of(
                                        context,
                                      ).enterText,
                                      suffix: IconButton(
                                        onPressed: () =>
                                            onRename(nameController.text),
                                        icon: const PhosphorIcon(
                                          PhosphorIconsLight.check,
                                          textDirection: .ltr,
                                        ),
                                        tooltip: AppLocalizations.of(
                                          context,
                                        ).save,
                                      ),
                                    ),
                                  ),
                                )
                              : Align(
                                  alignment: Alignment.centerLeft,
                                  child: Tooltip(
                                    message: entity.fileName,
                                    child: GestureDetector(
                                      onDoubleTap: () => onEdit(true),
                                      child: FileNameDisplay(
                                        entity: entity,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: palette.ink,
                                        ),
                                      ),
                                    ),
                                  ),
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
}
