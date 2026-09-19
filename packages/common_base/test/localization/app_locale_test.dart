import 'package:common_base/localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLocale', () {
    test('поддерживается только ru, он же fallback', () {
      expect(AppLocale.supported, const <Locale>[Locale('ru')]);
      expect(AppLocale.fallback, const Locale('ru'));
    });
  });

  group('AppLocale.resolve', () {
    Locale resolve(List<Locale>? deviceLocales) =>
        AppLocale.resolve(deviceLocales, AppLocale.supported);

    test('ru устройства берётся как есть', () {
      expect(resolve(const [Locale('ru')]), const Locale('ru'));
    });

    test('страна на выбор словаря не влияет', () {
      expect(resolve(const [Locale('ru', 'KZ')]), const Locale('ru'));
    });

    test('любой другой язык уходит на ru', () {
      expect(resolve(const [Locale('en', 'US')]), const Locale('ru'));
      expect(resolve(const [Locale('tr'), Locale('de')]), const Locale('ru'));
    });

    test('пустой список и отсутствие локалей — ru', () {
      expect(resolve(const []), const Locale('ru'));
      expect(resolve(null), const Locale('ru'));
    });
  });
}
