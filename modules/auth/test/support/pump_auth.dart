import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Эталон раскладки пакета дизайна: корпус 402 × 874.
const Size authSurfaceSize = Size(402, 874);

/// Узкий экран из чек-листа SPEC §8.
const Size authNarrowSize = Size(360, 640);

/// Отрисовка экрана входа в теме кита — общая обвязка тестов модуля.
///
/// Экраны сами рисуют `Scaffold`, поэтому обёрток здесь нет. [padding] —
/// безопасная зона: от неё считаются шапка и низ. Анимации по умолчанию
/// выключены: снимки воспроизводимы, диалог встаёт сразу.
Future<void> pumpAuth(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Size surfaceSize = authSurfaceSize,
  EdgeInsets padding = const EdgeInsets.only(top: 58, bottom: 34),
  bool disableAnimations = true,
}) async {
  // Размер окна, а не только поверхности рендера: экраны считают отступы
  // от `MediaQuery`, и снимок должен быть снят с той же раскладкой.
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = surfaceSize;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: brightness == Brightness.dark ? AlgTheme.dark() : AlgTheme.light(),
      locale: const Locale('ru'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // Копия родительского MediaQuery, а не новый набор: иначе `sizeOf`
      // и прочие метрики в тестах обнуляются.
      builder: (context, navigator) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          padding: padding,
          viewPadding: padding,
          textScaler: TextScaler.linear(textScale),
          disableAnimations: disableAnimations,
        ),
        child: navigator ?? const SizedBox.shrink(),
      ),
      home: child,
    ),
  );
  await tester.pump();
}
