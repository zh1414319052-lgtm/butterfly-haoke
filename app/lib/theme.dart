import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';

import 'cubits/settings.dart';
import 'theme/haoke_atelier_theme.dart';

const kWarmPaperDesignName = 'Warm Paper';
const kClassicFirstColor = Color(0xFFD97706);
const kClassicSecondColor = Color(0xFF2F7A52);
const kClassicThemePrimary = kClassicFirstColor;
const kClassicThemeSecondary = kClassicSecondColor;
const kClassicTheme = FlexSchemeColor(
  primary: kClassicThemePrimary,
  secondary: kClassicThemeSecondary,
);
const kClassicThemeData = FlexSchemeData(
  name: kWarmPaperDesignName,
  description: 'Warm Paper Atelier',
  light: kClassicTheme,
  dark: kClassicTheme,
);

const EdgeInsets settingsCardMargin = EdgeInsets.symmetric(
  horizontal: 14,
  vertical: 6,
);
const EdgeInsets settingsCardPadding = EdgeInsets.all(14);
const EdgeInsets settingsCardTitlePadding = EdgeInsets.only(
  left: 16,
  top: 10,
  right: 16,
);

ThemeData getThemeData(
  String name,
  bool dark, [
  VisualDensity? density,
  ColorScheme? overridden,
  bool highContrast = false,
  AppFont appFont = AppFont.comfortaa,
]) {
  final isAtelier =
      name.isEmpty || name == kWarmPaperDesignName || name == 'Classic';
  final color = getFlexThemeColor(name, dark);
  final fontFamily = appFont.family;
  final fontFamilyFallback = [
    'Noto Sans Arabic',
    if (appFont != AppFont.roboto) AppFont.roboto.family,
  ];
  ThemeData theme;
  if (isAtelier) {
    final scheme = buildHaokeAtelierColorScheme(
      dark: dark,
      highContrast: highContrast,
    );
    theme = ThemeData(
      useMaterial3: true,
      brightness: dark ? Brightness.dark : Brightness.light,
      colorScheme: scheme,
      fontFamily: fontFamily,
      fontFamilyFallback: fontFamilyFallback,
      visualDensity: density,
    );
  } else if (dark) {
    theme = FlexThemeData.dark(
      colors: color,
      useMaterial3: true,
      appBarElevation: 0,
      fontFamily: fontFamily,
      visualDensity: density,
      darkIsTrueBlack: highContrast,
      fontFamilyFallback: fontFamilyFallback,
    );
  } else {
    theme = FlexThemeData.light(
      colors: color,
      useMaterial3: true,
      appBarElevation: 0,
      fontFamily: fontFamily,
      visualDensity: density,
      lightIsWhite: highContrast,
      fontFamilyFallback: fontFamilyFallback,
    );
  }
  theme = applyHaokeAtelierOverrides(
    theme,
    dark: dark,
    highContrast: highContrast,
    applyAtelierScheme: isAtelier,
  );
  return theme.copyWith(
    tabBarTheme: const TabBarThemeData(tabAlignment: TabAlignment.center),
    // Let mouse drags grab the thumb at the edge of a desktop viewport.
    scrollbarTheme: switch (theme.platform) {
      TargetPlatform.linux || TargetPlatform.macOS || TargetPlatform.windows =>
        theme.scrollbarTheme.copyWith(crossAxisMargin: 0),
      _ => null,
    },
    sliderTheme: theme.sliderTheme.copyWith(year2023: false),
    progressIndicatorTheme: theme.progressIndicatorTheme.copyWith(
      year2023: false,
    ),
  );
}

InputDecorationTheme defaultDropdownInputDecorationTheme() {
  return const InputDecorationTheme(filled: true);
}

FlexSchemeColor getFlexThemeColor(String name, bool dark) {
  final color = FlexColor.schemesList.firstWhere(
    (scheme) => scheme.name == name,
    orElse: () => kClassicThemeData,
  );
  if (dark) return color.dark;
  return color.light;
}

List<String> getThemes() {
  return [kWarmPaperDesignName, 'Classic', ...FlexColor.schemesList.map((e) => e.name)];
}
