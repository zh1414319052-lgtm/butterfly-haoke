import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Scheme A — 「晨纸手账 · 暖光磨砂 / Warm Paper Atelier」 design tokens.
/// Light and Dark companion palettes with zero Material 3 lavender/purple tint.
@immutable
class HaokeAtelierPalette extends ThemeExtension<HaokeAtelierPalette> {
  final Brightness brightness;
  final Color canvasBase;
  final Color glowWarm;
  final Color glowSage;
  final Color cardSurface;
  final Color cardSolid;
  final Color cardRim;
  final Color cardShadow;
  final Color controlSurface;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color hairline;
  final Color accent;
  final Color accentLight;
  final Color accentDeep;
  final Color accentSoft;
  final Color accentChipBg;
  final Color accentText;
  final Color sageSoft;
  final Color sageText;
  final Color dockBg;
  final Color dockShadow;
  final Color dotAlert;

  const HaokeAtelierPalette({
    required this.brightness,
    required this.canvasBase,
    required this.glowWarm,
    required this.glowSage,
    required this.cardSurface,
    required this.cardSolid,
    required this.cardRim,
    required this.cardShadow,
    required this.controlSurface,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.hairline,
    required this.accent,
    required this.accentLight,
    required this.accentDeep,
    required this.accentSoft,
    required this.accentChipBg,
    required this.accentText,
    required this.sageSoft,
    required this.sageText,
    required this.dockBg,
    required this.dockShadow,
    required this.dotAlert,
  });

  static const light = HaokeAtelierPalette(
    brightness: Brightness.light,
    canvasBase: Color(0xFFF5F1E9),
    glowWarm: Color(0xFFFDECC8),
    glowSage: Color(0xFFE7F0E9),
    cardSurface: Color(0xEBFFFFFF), // 92% warm white
    cardSolid: Color(0xFFFFFDF9),
    cardRim: Color(0xFFFFFFFF),
    cardShadow: Color(0x14694E22),
    controlSurface: Color(0xD4FFFFFF),
    ink: Color(0xFF1F1B16),
    inkSecondary: Color(0xFF574C40),
    inkMuted: Color(0xFF8A7E70),
    hairline: Color(0x121F1B16),
    accent: Color(0xFFD97706),
    accentLight: Color(0xFFF5B43B),
    accentDeep: Color(0xFFC86B0A),
    accentSoft: Color(0xFFFEF0D2),
    accentChipBg: Color(0xFFFEF3C7),
    accentText: Color(0xFFB45309),
    sageSoft: Color(0xFFE7F0E9),
    sageText: Color(0xFF2F7A52),
    dockBg: Color(0xE0FFFCF6),
    dockShadow: Color(0x1F503C1C),
    dotAlert: Color(0xFFE11D48),
  );

  static const dark = HaokeAtelierPalette(
    brightness: Brightness.dark,
    canvasBase: Color(0xFF161411),
    glowWarm: Color(0xFF2F2313),
    glowSage: Color(0xFF1A2520),
    cardSurface: Color(0xFF201D18),
    cardSolid: Color(0xFF221E19),
    cardRim: Color(0x17FFF4E0),
    cardShadow: Color(0x66000000),
    controlSurface: Color(0xFF26221C),
    ink: Color(0xFFF5F0E7),
    inkSecondary: Color(0xFFC7BAA8),
    inkMuted: Color(0xFF9B8E7E),
    hairline: Color(0x14FFF4E0),
    accent: Color(0xFFF5B43B),
    accentLight: Color(0xFFF7C252),
    accentDeep: Color(0xFFD97706),
    accentSoft: Color(0x2EF5B43B),
    accentChipBg: Color(0x29F5B43B),
    accentText: Color(0xFFF6BE4F),
    sageSoft: Color(0x262F7A52),
    sageText: Color(0xFF86D1A5),
    dockBg: Color(0xEB211D18),
    dockShadow: Color(0x73000000),
    dotAlert: Color(0xFFFB7185),
  );

  static HaokeAtelierPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<HaokeAtelierPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  SystemUiOverlayStyle get systemOverlayStyle => brightness == Brightness.dark
      ? const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.light,
          systemNavigationBarContrastEnforced: false,
        )
      : const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
          systemNavigationBarColor: Colors.transparent,
          systemNavigationBarIconBrightness: Brightness.dark,
          systemNavigationBarContrastEnforced: false,
        );

  LinearGradient get primaryGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: brightness == Brightness.dark
        ? const [Color(0xFFF7C252), Color(0xFFD97706)]
        : const [Color(0xFFEA9824), Color(0xFFC86B0A)],
  );

  @override
  HaokeAtelierPalette copyWith({
    Brightness? brightness,
    Color? canvasBase,
    Color? glowWarm,
    Color? glowSage,
    Color? cardSurface,
    Color? cardSolid,
    Color? cardRim,
    Color? cardShadow,
    Color? controlSurface,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? hairline,
    Color? accent,
    Color? accentLight,
    Color? accentDeep,
    Color? accentSoft,
    Color? accentChipBg,
    Color? accentText,
    Color? sageSoft,
    Color? sageText,
    Color? dockBg,
    Color? dockShadow,
    Color? dotAlert,
  }) {
    return HaokeAtelierPalette(
      brightness: brightness ?? this.brightness,
      canvasBase: canvasBase ?? this.canvasBase,
      glowWarm: glowWarm ?? this.glowWarm,
      glowSage: glowSage ?? this.glowSage,
      cardSurface: cardSurface ?? this.cardSurface,
      cardSolid: cardSolid ?? this.cardSolid,
      cardRim: cardRim ?? this.cardRim,
      cardShadow: cardShadow ?? this.cardShadow,
      controlSurface: controlSurface ?? this.controlSurface,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      hairline: hairline ?? this.hairline,
      accent: accent ?? this.accent,
      accentLight: accentLight ?? this.accentLight,
      accentDeep: accentDeep ?? this.accentDeep,
      accentSoft: accentSoft ?? this.accentSoft,
      accentChipBg: accentChipBg ?? this.accentChipBg,
      accentText: accentText ?? this.accentText,
      sageSoft: sageSoft ?? this.sageSoft,
      sageText: sageText ?? this.sageText,
      dockBg: dockBg ?? this.dockBg,
      dockShadow: dockShadow ?? this.dockShadow,
      dotAlert: dotAlert ?? this.dotAlert,
    );
  }

  @override
  HaokeAtelierPalette lerp(ThemeExtension<HaokeAtelierPalette>? other, double t) {
    if (other is! HaokeAtelierPalette) return this;
    return HaokeAtelierPalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      canvasBase: Color.lerp(canvasBase, other.canvasBase, t)!,
      glowWarm: Color.lerp(glowWarm, other.glowWarm, t)!,
      glowSage: Color.lerp(glowSage, other.glowSage, t)!,
      cardSurface: Color.lerp(cardSurface, other.cardSurface, t)!,
      cardSolid: Color.lerp(cardSolid, other.cardSolid, t)!,
      cardRim: Color.lerp(cardRim, other.cardRim, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
      controlSurface: Color.lerp(controlSurface, other.controlSurface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentLight: Color.lerp(accentLight, other.accentLight, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentChipBg: Color.lerp(accentChipBg, other.accentChipBg, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      sageSoft: Color.lerp(sageSoft, other.sageSoft, t)!,
      sageText: Color.lerp(sageText, other.sageText, t)!,
      dockBg: Color.lerp(dockBg, other.dockBg, t)!,
      dockShadow: Color.lerp(dockShadow, other.dockShadow, t)!,
      dotAlert: Color.lerp(dotAlert, other.dotAlert, t)!,
    );
  }
}

/// Build the complete Scheme A (Warm Paper Atelier) ColorScheme overriding EVERY
/// M3 surfaceContainer* slot so zero default lavender/purple ever leaks into popups or sheets.
ColorScheme buildHaokeAtelierColorScheme({
  required bool dark,
  bool highContrast = false,
}) {
  if (dark) {
    return ColorScheme(
      brightness: Brightness.dark,
      primary: const Color(0xFFF5B43B),
      onPrimary: const Color(0xFF261804),
      primaryContainer: const Color(0xFF422C0D),
      onPrimaryContainer: const Color(0xFFFDE6B3),
      secondary: const Color(0xFF86D1A5),
      onSecondary: const Color(0xFF0B2417),
      secondaryContainer: const Color(0xFF1F382B),
      onSecondaryContainer: const Color(0xFFD2F3DF),
      tertiary: const Color(0xFFE5B57B),
      onTertiary: const Color(0xFF2B1906),
      tertiaryContainer: const Color(0xFF3E2A14),
      onTertiaryContainer: const Color(0xFFFBE2C2),
      error: const Color(0xFFFB7185),
      onError: const Color(0xFF3A0712),
      errorContainer: const Color(0xFF5C1524),
      onErrorContainer: const Color(0xFFFFD9DF),
      surface: highContrast ? const Color(0xFF000000) : const Color(0xFF161411),
      onSurface: const Color(0xFFF5F0E7),
      onSurfaceVariant: const Color(0xFFB3A695),
      outline: const Color(0xFF6B6155),
      outlineVariant: const Color(0xFF322C25),
      shadow: const Color(0xFF000000),
      scrim: const Color(0xB3000000),
      inverseSurface: const Color(0xFFF5F1E9),
      onInverseSurface: const Color(0xFF1F1B16),
      inversePrimary: const Color(0xFFB45309),
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: highContrast
          ? const Color(0xFF000000)
          : const Color(0xFF12100D),
      surfaceContainerLow: const Color(0xFF1B1814),
      surfaceContainer: const Color(0xFF201D18),
      surfaceContainerHigh: const Color(0xFF28231D),
      surfaceContainerHighest: const Color(0xFF322C25),
    );
  }
  return ColorScheme(
    brightness: Brightness.light,
    primary: const Color(0xFFD97706),
    onPrimary: const Color(0xFFFFFFFF),
    primaryContainer: const Color(0xFFFEF0D2),
    onPrimaryContainer: const Color(0xFF78350F),
    secondary: const Color(0xFF2F7A52),
    onSecondary: const Color(0xFFFFFFFF),
    secondaryContainer: const Color(0xFFE7F0E9),
    onSecondaryContainer: const Color(0xFF17452D),
    tertiary: const Color(0xFFB45309),
    onTertiary: const Color(0xFFFFFFFF),
    tertiaryContainer: const Color(0xFFFEF3C7),
    onTertiaryContainer: const Color(0xFF78350F),
    error: const Color(0xFFDC2626),
    onError: const Color(0xFFFFFFFF),
    errorContainer: const Color(0xFFFEE2E2),
    onErrorContainer: const Color(0xFF7F1D1D),
    surface: highContrast ? const Color(0xFFFFFFFF) : const Color(0xFFF5F1E9),
    onSurface: const Color(0xFF1F1B16),
    onSurfaceVariant: const Color(0xFF6E6356),
    outline: const Color(0xFFA89C8E),
    outlineVariant: const Color(0xFFE5DDD0),
    shadow: const Color(0xFF3B2B13),
    scrim: const Color(0x7518140F),
    inverseSurface: const Color(0xFF26211B),
    onInverseSurface: const Color(0xFFFAF6EE),
    inversePrimary: const Color(0xFFF5B43B),
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: const Color(0xFFFFFDF9),
    surfaceContainerLow: const Color(0xFFFAF6EE),
    surfaceContainer: const Color(0xFFF4EFE5),
    surfaceContainerHigh: const Color(0xFFEFE8DC),
    surfaceContainerHighest: const Color(0xFFE8DFD0),
  );
}

/// Apply all Warm Paper Atelier surface, popup, menu, dialog, sheet, button,
/// and system bar overrides to a ThemeData.
ThemeData applyHaokeAtelierOverrides(
  ThemeData base, {
  required bool dark,
  required bool highContrast,
  bool applyAtelierScheme = true,
}) {
  final palette = dark ? HaokeAtelierPalette.dark : HaokeAtelierPalette.light;
  final scheme = applyAtelierScheme
      ? buildHaokeAtelierColorScheme(dark: dark, highContrast: highContrast)
      : base.colorScheme.copyWith(surfaceTint: Colors.transparent);

  final popupBg = dark ? const Color(0xFA24201B) : const Color(0xFAFFFDF9);
  final borderSide = BorderSide(
    color: dark ? const Color(0x20FFF4E0) : const Color(0xFFECE4D6),
    width: 1,
  );

  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    cardColor: palette.cardSolid,
    dividerColor: palette.hairline,
    extensions: [
      ...base.extensions.values.where((e) => e is! HaokeAtelierPalette),
      palette,
    ],
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      elevation: 0,
      foregroundColor: scheme.onSurface,
      systemOverlayStyle: palette.systemOverlayStyle,
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: palette.cardSolid,
      surfaceTintColor: Colors.transparent,
      elevation: dark ? 2 : 1.5,
      shadowColor: palette.cardShadow,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(18)),
        side: borderSide,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: popupBg,
      surfaceTintColor: Colors.transparent,
      elevation: 14,
      shadowColor: Colors.black.withValues(alpha: dark ? 0.55 : 0.22),
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(24)),
        side: borderSide,
      ),
      titleTextStyle: base.textTheme.titleLarge?.copyWith(
        color: scheme.onSurface,
        fontWeight: FontWeight.w700,
        fontSize: 18,
      ),
      contentTextStyle: base.textTheme.bodyMedium?.copyWith(
        color: palette.inkSecondary,
        height: 1.45,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: popupBg,
      surfaceTintColor: Colors.transparent,
      elevation: 10,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(16)),
        side: borderSide,
      ),
    ),
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(popupBg),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(10),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(14)),
            side: borderSide,
          ),
        ),
      ),
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(popupBg),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(10),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(14)),
            side: borderSide,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.cardSolid,
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: borderSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(14)),
          borderSide: borderSide,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: popupBg,
      modalBackgroundColor: popupBg,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: scheme.outlineVariant,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF2D2720) : const Color(0xFF26211B),
      contentTextStyle: const TextStyle(
        color: Color(0xFFFAF6EE),
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      actionTextColor: const Color(0xFFF6BE4F),
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      backgroundColor: WidgetStatePropertyAll(palette.cardSolid),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: WidgetStatePropertyAll(dark ? 1 : 2),
      shadowColor: WidgetStatePropertyAll(palette.cardShadow),
      side: WidgetStatePropertyAll(borderSide),
      shape: const WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(15)),
        ),
      ),
      hintStyle: WidgetStatePropertyAll(
        TextStyle(color: palette.inkMuted, fontSize: 13.5),
      ),
      textStyle: WidgetStatePropertyAll(
        TextStyle(color: palette.ink, fontSize: 13.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: palette.accentText,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: palette.cardSolid,
      selectedColor: palette.accentSoft,
      side: borderSide,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(99)),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: palette.hairline,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.cardSolid,
      hintStyle: TextStyle(color: palette.inkMuted),
      border: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: borderSide,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: borderSide,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.dockBg,
      surfaceTintColor: Colors.transparent,
      indicatorColor: palette.accentSoft,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? palette.accentText : palette.inkMuted,
          size: 20,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? palette.accentText : palette.inkMuted,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 11.5,
        );
      }),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: palette.canvasBase,
      indicatorColor: palette.accentSoft,
      selectedIconTheme: IconThemeData(color: palette.accentText),
      unselectedIconTheme: IconThemeData(color: palette.inkMuted),
      selectedLabelTextStyle: TextStyle(
        color: palette.accentText,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// Lightweight, 120Hz-friendly full-bleed ambient Warm Paper Atelier backdrop
/// (pure radial gradients in RepaintBoundary — zero BackdropFilter overhead).
class HaokeAtelierBackdrop extends StatelessWidget {
  final Widget child;
  const HaokeAtelierBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final palette = HaokeAtelierPalette.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.systemOverlayStyle,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(color: palette.canvasBase),
              child: CustomPaint(
                painter: _AtelierGlowPainter(
                  warmGlow: palette.glowWarm,
                  sageGlow: palette.glowSage,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _AtelierGlowPainter extends CustomPainter {
  final Color warmGlow;
  final Color sageGlow;

  const _AtelierGlowPainter({required this.warmGlow, required this.sageGlow});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final warmCenter = Offset(size.width * 0.12, size.height * 0.06);
    final warmRadius = size.longestSide * 0.50;
    final warmPaint = Paint()
      ..shader = RadialGradient(
        colors: [warmGlow, warmGlow.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: warmCenter, radius: warmRadius));
    canvas.drawCircle(warmCenter, warmRadius, warmPaint);

    final sageCenter = Offset(size.width * 0.92, size.height * 0.24);
    final sageRadius = size.longestSide * 0.44;
    final sagePaint = Paint()
      ..shader = RadialGradient(
        colors: [sageGlow, sageGlow.withValues(alpha: 0)],
      ).createShader(Rect.fromCircle(center: sageCenter, radius: sageRadius));
    canvas.drawCircle(sageCenter, sageRadius, sagePaint);
  }

  @override
  bool shouldRepaint(_AtelierGlowPainter oldDelegate) =>
      oldDelegate.warmGlow != warmGlow || oldDelegate.sageGlow != sageGlow;
}
