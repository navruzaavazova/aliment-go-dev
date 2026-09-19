import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Строит дерево с делегатами и отдаёт словарь так, как его увидит экран.
  Future<AppLocalizations> localeOf(WidgetTester tester, Locale locale) async {
    late AppLocalizations dictionary;

    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            dictionary = context.locale;

            return const SizedBox.shrink();
          },
        ),
      ),
    );

    return dictionary;
  }

  group('context.locale', () {
    testWidgets('ru — русский словарь', (tester) async {
      final dictionary = await localeOf(tester, const Locale('ru'));

      expect(dictionary.commonRetry, 'Повторить');
      expect(
        dictionary.commonNoConnection,
        'Нет соединения. Проверьте интернет и попробуйте снова',
      );
      expect(
        dictionary.commonSomethingWentWrong,
        'Что-то пошло не так. Попробуйте ещё раз',
      );
    });
  });
}
