import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Отрисовка виджета кита в теме кита — общая обвязка всех тестов модуля.
///
/// Локализация подключена всегда: строки кита (подписи Semantics) живут
/// в ARB, и без `Localizations` в дереве виджет упадёт.
/// [surfaceSize] подгоняет окно под содержимое — goldens кита снимаются
/// с отдельных компонентов, а не с экрана целиком. [settle] выключается там,
/// где в дереве живёт бесконечная анимация.
Future<void> pumpKit(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
  Locale locale = const Locale('ru'),
  double textScale = 1,
  Size surfaceSize = const Size(390, 844),
  EdgeInsets padding = const EdgeInsets.all(20),
  bool settle = true,
}) async {
  await tester.binding.setSurfaceSize(surfaceSize);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.dark ? AlgTheme.dark() : AlgTheme.light(),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Копия родительского MediaQuery, а не новый набор: иначе `sizeOf`
      // и прочие метрики в тестах обнуляются.
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: Center(
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      ),
    ),
  );
  // Бесконечная анимация (индикатор загрузки) не даёт дереву успокоиться —
  // такие снимки делаются после одного кадра.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}
