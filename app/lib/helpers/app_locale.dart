import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../main.dart';

const Locale kEnglishLocale = Locale('en');
const Locale kSimplifiedChineseLocale = Locale('zh');
const List<Locale> kSupportedAppLocales = [
  kEnglishLocale,
  kSimplifiedChineseLocale,
];

/// Extracts the normalized primary BCP-47 language subtag (e.g. `zh-Hant-TW` -> `zh`).
String primaryLanguageSubtag(String rawTag) {
  final normalized = rawTag.trim().replaceAll('_', '-');
  if (normalized.isEmpty) return '';
  final primary = normalized.split('-').first.trim().toLowerCase();
  return primary;
}

/// Parses a BCP-47 language tag while distinguishing 4-letter script subtags
/// from 2-letter/3-digit region subtags.
Locale? parseLocaleTag(String localeTag) {
  final normalized = localeTag.trim().replaceAll('_', '-');
  if (normalized.isEmpty) return null;
  final parts = normalized
      .split('-')
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (parts.isEmpty) return null;
  final languageCode = parts[0].toLowerCase();
  String? scriptCode;
  String? countryCode;
  for (var i = 1; i < parts.length; i++) {
    final part = parts[i];
    if (part.length == 4 && scriptCode == null) {
      scriptCode =
          part[0].toUpperCase() + part.substring(1).toLowerCase();
    } else if ((part.length == 2 || part.length == 3) && countryCode == null) {
      countryCode = part.toUpperCase();
    }
  }
  return Locale.fromSubtags(
    languageCode: languageCode,
    scriptCode: scriptCode,
    countryCode: countryCode,
  );
}

/// Resolves the app locale strictly from the FIRST item in the system preferred
/// locale list:
/// - Any `zh` variant (`zh`, `zh-CN`, `zh-SG`, `zh-Hans`, `zh-Hant`, `zh-HK`, `zh-TW`, ...)
///   -> Simplified Chinese (`Locale('zh')`)
/// - `en` or any non-`zh` / non-`en` language, or unavailable -> English (`Locale('en')`)
/// Subsequent fallback locales in the system list are intentionally ignored.
Locale resolvePrimarySystemLocale(Iterable<Locale>? preferredLocales) {
  Locale? first;
  if (preferredLocales != null && preferredLocales.isNotEmpty) {
    first = preferredLocales.first;
  } else {
    final platformLocales =
        WidgetsBinding.instance.platformDispatcher.locales;
    if (platformLocales.isNotEmpty) {
      first = platformLocales.first;
    }
  }
  if (first == null) return kEnglishLocale;
  final subtag = primaryLanguageSubtag(first.languageCode);
  return subtag == 'zh' ? kSimplifiedChineseLocale : kEnglishLocale;
}

/// Normalizes an explicit in-app language preference tag to `''` (system), `'zh'`, or `'en'`.
String normalizeConfiguredLocaleTag(String configuredLocaleTag) {
  final trimmed = configuredLocaleTag.trim();
  if (trimmed.isEmpty) return '';
  return primaryLanguageSubtag(trimmed) == 'zh' ? 'zh' : 'en';
}

/// Resolves the active application locale from user setting (if set) or strictly
/// from the primary system locale when set to follow system.
Locale resolveAppLocale({
  required String configuredLocaleTag,
  Iterable<Locale>? systemLocales,
}) {
  final normalized = normalizeConfiguredLocaleTag(configuredLocaleTag);
  final resolved = switch (normalized) {
    'zh' => kSimplifiedChineseLocale,
    'en' => kEnglishLocale,
    _ => resolvePrimarySystemLocale(systemLocales),
  };
  Intl.defaultLocale = resolved.languageCode == 'zh' ? 'zh_CN' : 'en_US';
  return resolved;
}

bool isChineseLocale(Locale locale) =>
    primaryLanguageSubtag(locale.languageCode) == 'zh';

String localizedApplicationNameForLocale(
  Locale locale, {
  bool nightly = isNightly,
}) {
  if (isChineseLocale(locale)) {
    return nightly ? '林伍德蝴蝶每日构建版' : '林伍德蝴蝶';
  }
  return nightly ? 'Linwood Butterfly Nightly' : 'Linwood Butterfly';
}

String localizedShortApplicationNameForLocale(
  Locale locale, {
  bool nightly = isNightly,
}) {
  if (isChineseLocale(locale)) {
    return nightly ? '林伍德蝴蝶每日构建版' : '林伍德蝴蝶';
  }
  return nightly ? 'Butterfly Nightly' : 'Butterfly';
}

String localizedApplicationName(BuildContext context) =>
    localizedApplicationNameForLocale(Localizations.localeOf(context));

String localizedShortApplicationName(BuildContext context) =>
    localizedShortApplicationNameForLocale(Localizations.localeOf(context));
