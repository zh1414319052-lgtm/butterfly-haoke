import 'dart:typed_data';

import 'package:butterfly/theme/haoke_atelier_theme.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

Offset _positionTooltipOutsideCard(TooltipPositionContext context) =>
    positionDependentBox(
      size: context.overlaySize,
      childSize: context.tooltipSize,
      target: context.target,
      verticalOffset: context.targetSize.height / 2 + 8,
      preferBelow: context.preferBelow,
    );

class AssetCard extends StatelessWidget {
  const AssetCard({
    super.key,
    required this.metadata,
    required this.thumbnail,
    required this.onTap,
    this.name,
    this.tooltip,
    this.height = 128,
  });
  final String? name;
  final String? tooltip;
  final FileMetadata? metadata;
  final Uint8List? thumbnail;
  final VoidCallback onTap;
  final double height;

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    final labelText = (metadata?.name.isNotEmpty ?? false)
        ? metadata!.name
        : (name ?? '');

    return Tooltip(
      message: tooltip ?? name ?? metadata?.name,
      waitDuration: const Duration(seconds: 1),
      positionDelegate: _positionTooltipOutsideCard,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height),
        child: AspectRatio(
          aspectRatio: kThumbnailRatio,
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.cardSurface,
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              border: Border.all(color: palette.cardRim, width: 1),
              boxShadow: [
                BoxShadow(
                  color: palette.cardShadow,
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              child: Stack(
                children: [
                  if (thumbnail?.isNotEmpty ?? false)
                    Positioned.fill(
                      child: Image.memory(
                        thumbnail!,
                        fit: .cover,
                        gaplessPlayback: true,
                        alignment: Alignment.center,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Icon(
                              PhosphorIconsLight.warningCircle,
                              color: palette.inkMuted,
                            ),
                          );
                        },
                      ),
                    ),
                  if (labelText.isNotEmpty)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        margin: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.all(
                            Radius.circular(10),
                          ),
                          color: palette.cardSolid.withValues(alpha: 0.92),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Text(
                          labelText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: palette.ink,
                          ),
                        ),
                      ),
                    ),
                  Positioned.fill(
                    child: Material(
                      type: .transparency,
                      child: InkWell(onTap: onTap),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
