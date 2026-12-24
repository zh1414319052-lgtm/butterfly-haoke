import 'dart:ui';

import 'package:butterfly/helpers/app_locale.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('System primary language policy', () {
    test('maps any zh variant primary locale to Simplified Chinese', () {
      expect(
        resolvePrimarySystemLocale([const Locale('zh')]),
        kSimplifiedChineseLocale,
      );
      expect(
        resolvePrimarySystemLocale([const Locale('zh', 'CN')]),
        kSimplifiedChineseLocale,
      );
      expect(
        resolvePrimarySystemLocale([
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'),
          const Locale('en', 'US'),
        ]),
        kSimplifiedChineseLocale,
      );
      expect(
        resolvePrimarySystemLocale([
          const Locale('zh', 'HK'),
          const Locale('en', 'US'),
        ]),
        kSimplifiedChineseLocale,
      );
      expect(
        resolvePrimarySystemLocale([
          const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'SG'),
        ]),
        kSimplifiedChineseLocale,
      );
    });

    test('uses only the FIRST locale and never falls through to secondary zh', () {
      expect(
        resolvePrimarySystemLocale([
          const Locale('en', 'US'),
          const Locale('zh', 'CN'),
        ]),
        kEnglishLocale,
      );
      expect(
        resolvePrimarySystemLocale([
          const Locale('ja', 'JP'),
          const Locale('zh', 'TW'),
        ]),
        kEnglishLocale,
      );
      expect(
        resolvePrimarySystemLocale([
          const Locale('de', 'DE'),
          const Locale('zh', 'CN'),
        ]),
        kEnglishLocale,
      );
    });

    test('parseLocaleTag distinguishes script and region codes', () {
      final hant = parseLocaleTag('zh-Hant');
      expect(hant?.languageCode, 'zh');
      expect(hant?.scriptCode, 'Hant');
      expect(hant?.countryCode, isNull);

      final ptBr = parseLocaleTag('pt-BR');
      expect(ptBr?.languageCode, 'pt');
      expect(ptBr?.scriptCode, isNull);
      expect(ptBr?.countryCode, 'BR');
    });

    test('switches nightly display name by resolved locale', () {
      expect(
        localizedApplicationNameForLocale(kSimplifiedChineseLocale, nightly: true),
        '林伍德蝴蝶每日构建版',
      );
      expect(
        localizedApplicationNameForLocale(kEnglishLocale, nightly: true),
        'Linwood Butterfly Nightly',
      );
      expect(
        localizedApplicationNameForLocale(kSimplifiedChineseLocale, nightly: false),
        '林伍德蝴蝶',
      );
      expect(
        localizedApplicationNameForLocale(kEnglishLocale, nightly: false),
        'Linwood Butterfly',
      );
    });
  });
}
