import 'package:butterfly/api/file_system.dart';
import 'package:butterfly/cubits/settings.dart';
import 'package:butterfly/dialogs/packs/select.dart';
import 'package:butterfly/helpers/quick_brush.dart';
import 'package:butterfly/views/toolbar/view.dart';
import 'package:butterfly_api/butterfly_api.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:butterfly/src/generated/i18n/app_localizations.dart';
import 'package:material_leap/material_leap.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:collection/collection.dart';

import '../../bloc/document_bloc.dart';

enum ColorPickerToolbarAction { delete, pin, eyeDropper, clearFill }

const _kQuickStrokeWidths = <double>[1.5, 3.0, 5.0, 10.0, 18.0];

class ColorToolbarView extends StatefulWidget implements PreferredSizeWidget {
  final SRGBColor color;
  final List<Widget> actions;
  final ValueChanged<SRGBColor> onChanged;
  final SRGBColor? fillColor;
  final ValueChanged<SRGBColor>? onFillColorChanged;
  final void Function(SRGBColor color, double? width)? onQuickBrushApplied;
  final void Function(BuildContext)? onEyeDropper;
  final double? strokeWidth;
  final void Function(double)? onStrokeWidthChanged;

  const ColorToolbarView({
    super.key,
    required this.color,
    required this.onChanged,
    this.fillColor,
    this.onFillColorChanged,
    this.onQuickBrushApplied,
    this.onEyeDropper,
    this.actions = const [],
    this.strokeWidth,
    this.onStrokeWidthChanged,
  });

  @override
  State<ColorToolbarView> createState() => _ColorToolbarViewState();

  @override
  Size get preferredSize => kToolbarSmall;
}

class _ColorToolbarViewState extends State<ColorToolbarView> {
  late final ButterflyFileSystem _fileSystem;
  final ScrollController _scrollController = .new();
  Future<PackItem<ColorPalette>?>? _colorPalette;

  @override
  void initState() {
    super.initState();
    _fileSystem = context.read<ButterflyFileSystem>();
    _colorPalette = _loadPalette();
    QuickBrushStore.ensureLoaded();
  }

  Future<PackItem<ColorPalette>?> _loadPalette() async {
    final settings = context.read<SettingsCubit>().state;
    final location = settings.selectedPalette;
    if (location != null) {
      final packs = await _fileSystem.getCoreAndUserPacks();
      final pack = packs
          .firstWhereOrNull((pack) => pack.$1 == location.namespace)
          ?.$2;
      final palette = pack?.getNamedPalettes().firstWhereOrNull(
        (e) => e.name == location.key,
      );
      if (pack != null && palette != null) {
        return palette.toPack(pack, location.namespace);
      }
    }
    return _fileSystem.findDefaultPalette();
  }

  @override
  void didUpdateWidget(covariant ColorToolbarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.color != widget.color ||
        oldWidget.fillColor != widget.fillColor ||
        oldWidget.strokeWidth != widget.strokeWidth ||
        oldWidget.onEyeDropper != widget.onEyeDropper ||
        oldWidget.actions != widget.actions) {
      setState(() {});
    }
  }

  Future<void> _updatePalette(
    PackItem<ColorPalette> selected,
    ColorPalette palette,
  ) async {
    var location = selected.location;
    var newPack = selected.pack.setPalette(selected.key, palette);
    await _fileSystem.updatePack(location, newPack);
    setState(() {
      _colorPalette = Future.value(PackItem(location, newPack, palette));
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _addColor(PackItem<ColorPalette>? selected) async {
    final settingsCubit = context.read<SettingsCubit>();
    final response =
        await showDialog<ColorPickerResponse<ColorPickerToolbarAction>>(
          context: context,
          builder: (context) => ColorPicker<ColorPickerToolbarAction>(
            value: widget.color,
            suggested: settingsCubit.state.recentColors,
            secondaryActions: widget.onEyeDropper == null
                ? null
                : (close) => [
                    OutlinedButton(
                      onPressed: () =>
                          close(ColorPickerToolbarAction.eyeDropper),
                      child: Text(AppLocalizations.of(context).eyeDropper),
                    ),
                  ],
            primaryActions: _colorPalette == null
                ? null
                : (close) => [
                    OutlinedButton(
                      onPressed: () => close(ColorPickerToolbarAction.pin),
                      child: Text(AppLocalizations.of(context).pin),
                    ),
                  ],
          ),
        );
    if (response == null) return;
    final srgb = response.toSRGB();
    if (response.action == .eyeDropper) {
      widget.onEyeDropper?.call(context);
      return;
    }
    widget.onChanged(srgb);
    if (response.action != .pin) {
      settingsCubit.addRecentColors(srgb);
      return;
    }
    if (selected != null) {
      _updatePalette(
        selected,
        selected.item.copyWith(
          colors: List<SRGBColor>.from(selected.item.colors)..add(srgb),
        ),
      );
    }
  }

  void _changeColor(
    PackItem<ColorPalette> palette,
    int index,
    SRGBColor value,
  ) async {
    final settingsCubit = context.read<SettingsCubit>();
    final response =
        await showDialog<ColorPickerResponse<ColorPickerToolbarAction>>(
          context: context,
          builder: (context) => ColorPicker<ColorPickerToolbarAction>(
            value: value,
            suggested: settingsCubit.state.recentColors,
            secondaryActions: (close) => [
              OutlinedButton(
                onPressed: () => close(ColorPickerToolbarAction.delete),
                child: Text(AppLocalizations.of(context).delete),
              ),
            ],
          ),
        );
    if (response == null) return;
    if (response.action == .delete) {
      _updatePalette(
        palette,
        palette.item.copyWith(
          colors: List<SRGBColor>.from(palette.item.colors)..removeAt(index),
        ),
      );
    } else {
      _updatePalette(
        palette,
        palette.item.copyWith(
          colors: List<SRGBColor>.from(palette.item.colors)
            ..[index] = response.toSRGB(),
        ),
      );
    }
    widget.onChanged(response.toSRGB());
  }

  Future<void> _pickFillColor() async {
    final fillColor = widget.fillColor;
    final onFillColorChanged = widget.onFillColorChanged;
    if (fillColor == null || onFillColorChanged == null) return;
    final settingsCubit = context.read<SettingsCubit>();
    final loc = AppLocalizations.of(context);
    final response =
        await showDialog<ColorPickerResponse<ColorPickerToolbarAction>>(
          context: context,
          builder: (context) => ColorPicker<ColorPickerToolbarAction>(
            value: fillColor.a == 0
                ? widget.color.withValues(a: 96)
                : fillColor,
            suggested: settingsCubit.state.recentColors,
            secondaryActions: (close) => [
              OutlinedButton(
                onPressed: () => close(ColorPickerToolbarAction.clearFill),
                child: Text(loc.clearFillColor),
              ),
            ],
          ),
        );
    if (response == null) return;
    if (response.action == .clearFill) {
      onFillColorChanged(const SRGBColor(0x00000000));
      return;
    }
    final picked = response.toSRGB();
    onFillColorChanged(picked);
    settingsCubit.addRecentColors(picked);
  }

  Widget _buildQuickBrushSlots(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final colorScheme = ColorScheme.of(context);
    return ValueListenableBuilder<List<QuickBrushSlot>>(
      valueListenable: QuickBrushStore.slots,
      builder: (context, slots, _) {
        return Row(
          mainAxisSize: .min,
          children: List.generate(slots.length, (index) {
            final slot = slots[index];
            final matchesColor = widget.color == slot.color;
            final matchesWidth =
                widget.strokeWidth == null ||
                (widget.strokeWidth! - slot.width).abs() < 0.25;
            final isSelected = matchesColor && matchesWidth;
            final dotDiameter = (6.0 + (slot.width.clamp(1.0, 20.0) * 0.65))
                .clamp(7.0, 18.0);
            final widthText = slot.width == slot.width.roundToDouble()
                ? slot.width.round().toString()
                : slot.width.toStringAsFixed(1);
            return Tooltip(
              message: loc.quickBrushTooltip(index + 1),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: InkWell(
                  borderRadius: const BorderRadius.all(Radius.circular(10)),
                  onTap: () => widget.onQuickBrushApplied?.call(
                    slot.color,
                    slot.width,
                  ),
                  onLongPress: () => _saveQuickBrushSlot(index),
                  onSecondaryTap: () => _saveQuickBrushSlot(index),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colorScheme.primaryContainer
                          : colorScheme.surfaceContainerHighest.withValues(
                              alpha: 0.55,
                            ),
                      borderRadius: const BorderRadius.all(Radius.circular(10)),
                      border: Border.all(
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.outlineVariant,
                        width: isSelected ? 1.8 : 1.0,
                      ),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: dotDiameter,
                          height: dotDiameter,
                          decoration: BoxDecoration(
                            color: slot.color.toColor(),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.outline.withValues(
                                alpha: 0.45,
                              ),
                              width: 0.8,
                            ),
                          ),
                        ),
                        Positioned(
                          right: 2,
                          bottom: 1,
                          child: Text(
                            widthText,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              height: 1,
                              color: isSelected
                                  ? colorScheme.onPrimaryContainer
                                  : colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }

  Future<void> _saveQuickBrushSlot(int index) async {
    final currentSlots = QuickBrushStore.slots.value;
    final fallbackWidth = index < currentSlots.length
        ? currentSlots[index].width
        : 3.0;
    final width = widget.strokeWidth ?? fallbackWidth;
    await QuickBrushStore.saveSlot(index, widget.color, width);
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).quickBrushSaved(index + 1)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildFillColorButton(BuildContext context) {
    final fillColor = widget.fillColor!;
    final loc = AppLocalizations.of(context);
    final colorScheme = ColorScheme.of(context);
    final hasFill = fillColor.a > 0;
    return Tooltip(
      message: loc.fillColorTooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          onTap: _pickFillColor,
          onLongPress: () =>
              widget.onFillColorChanged?.call(const SRGBColor(0x00000000)),
          onSecondaryTap: () =>
              widget.onFillColorChanged?.call(const SRGBColor(0x00000000)),
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: hasFill
                  ? colorScheme.secondaryContainer.withValues(alpha: 0.65)
                  : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: const BorderRadius.all(Radius.circular(10)),
              border: Border.all(
                color: hasFill ? colorScheme.primary : colorScheme.outlineVariant,
              ),
            ),
            child: Row(
              mainAxisSize: .min,
              spacing: 4,
              children: [
                PhosphorIcon(
                  hasFill
                      ? PhosphorIconsFill.paintBucket
                      : PhosphorIconsLight.paintBucket,
                  size: 18,
                ),
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: hasFill ? fillColor.toColor() : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colorScheme.outline,
                      width: 1.2,
                    ),
                  ),
                  child: hasFill
                      ? null
                      : Center(
                          child: Transform.rotate(
                            angle: -0.785,
                            child: Container(
                              width: 12,
                              height: 1.4,
                              color: colorScheme.error,
                            ),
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

  Widget _buildQuickWidths(BuildContext context) {
    final current = widget.strokeWidth!;
    final colorScheme = ColorScheme.of(context);
    return Row(
      mainAxisSize: .min,
      children: _kQuickStrokeWidths.map((preset) {
        final selected = (current - preset).abs() < 0.25;
        final label = preset == preset.roundToDouble()
            ? preset.round().toString()
            : preset.toStringAsFixed(1);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: InkWell(
            borderRadius: const BorderRadius.all(Radius.circular(8)),
            onTap: () => widget.onStrokeWidthChanged?.call(preset),
            child: Container(
              constraints: const BoxConstraints(minWidth: 28, minHeight: 30),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? colorScheme.primaryContainer
                    : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                borderRadius: const BorderRadius.all(Radius.circular(8)),
                border: Border.all(
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.read<DocumentBloc>().state;
    if (state is! DocumentLoadSuccess) return const SizedBox.shrink();
    SRGBColor color = widget.color.withValues(a: 255);

    return FutureBuilder<PackItem<ColorPalette>?>(
      future: _colorPalette,
      builder: (context, snapshot) {
        if (snapshot.connectionState == .waiting) {
          return const SizedBox.shrink();
        }
        final selected = snapshot.data;
        final palette = selected?.item ?? ColorPalette();
        return Scrollbar(
          controller: _scrollController,
          child: Directionality(
            textDirection: .ltr,
            child: ListView(
              shrinkWrap: true,
              scrollDirection: .horizontal,
              controller: _scrollController,
              children: [
                if (widget.actions.isNotEmpty) ...[
                  ...widget.actions,
                  const VerticalDivider(),
                ],
                if (widget.onQuickBrushApplied != null) ...[
                  Center(child: _buildQuickBrushSlots(context)),
                  const VerticalDivider(),
                ],
                if (widget.fillColor != null &&
                    widget.onFillColorChanged != null) ...[
                  Center(child: _buildFillColorButton(context)),
                  const VerticalDivider(),
                ],
                if (widget.strokeWidth != null &&
                    widget.onStrokeWidthChanged != null) ...[
                  Center(child: _buildQuickWidths(context)),
                  const SizedBox(width: 4),
                  Center(
                    child: SizedBox(
                      width: 150,
                      child: NumberInput(
                        value: widget.strokeWidth!,
                        min: 0,
                        step: 0.1,
                        fractionDigits: 1,
                        errorText: AppLocalizations.of(context).error,
                        onChanged: widget.onStrokeWidthChanged,
                      ),
                    ),
                  ),
                  const VerticalDivider(),
                ],
                if (!palette.colors.contains(color)) ...[
                  ColorButton.srgb(
                    color: widget.color,
                    selected: true,
                    onTap: () => _addColor(selected),
                  ),
                  const VerticalDivider(),
                ],
                if (selected != null) ...[
                  ...List.generate(palette.colors.length, (index) {
                    final value = palette.colors[index];

                    return ColorButton.srgb(
                      color: value,
                      selected: value == color,
                      onTap: () => widget.onChanged(value),
                      onSecondaryTap: () =>
                          _changeColor(selected, index, value),
                      onLongPress: () => _changeColor(selected, index, value),
                    );
                  }),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: InkWell(
                      onTap: () => _addColor(selected),
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                      child: const AspectRatio(
                        aspectRatio: 1,
                        child: PhosphorIcon(PhosphorIconsLight.plus),
                      ),
                    ),
                  ),
                ],
                AspectRatio(
                  aspectRatio: 1,
                  child: IconButton(
                    onPressed: () async {
                      final result = await showDialog<PackItem<ColorPalette>>(
                        context: context,
                        builder: (context) => SelectPackAssetDialog(
                          selected: selected?.location,
                          getItems: (pack) => pack.getNamedPalettes(),
                        ),
                      );

                      if (result == null) return;
                      context.read<SettingsCubit>().changeSelectedPalette(
                        result.location,
                      );
                      setState(() {
                        _colorPalette = Future.value(result);
                      });
                    },
                    icon: const PhosphorIcon(PhosphorIconsLight.package),
                    tooltip: AppLocalizations.of(context).selectAsset,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
