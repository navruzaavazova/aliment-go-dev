import 'package:alimentgo/alimentgo_app.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('приложение рендерит пустой экран на ru со словарём', (
    tester,
  ) async {
    await tester.pumpWidget(const AlimentgoApp());

    final context = tester.element(find.byType(Scaffold));

    expect(Localizations.localeOf(context), const Locale('ru'));
    expect(context.locale.commonRetry, 'Повторить');
  });

  testWidgets('чужая локаль устройства уходит на ru', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    await tester.pumpWidget(const AlimentgoApp());

    final context = tester.element(find.byType(Scaffold));

    expect(Localizations.localeOf(context), const Locale('ru'));
  });
}
