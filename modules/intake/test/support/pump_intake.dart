import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Эталон раскладки пакета дизайна: корпус 402 × 874.
const Size intakeSurfaceSize = Size(402, 874);

/// Отрисовка экрана анкеты в светлой теме кита — общая обвязка тестов модуля.
///
/// Снимки анкеты — только в светлой теме (D48), поэтому темы в параметрах
/// нет. [padding] — безопасная зона: от неё считаются шапка и низ. Анимации
/// по умолчанию выключены: снимки воспроизводимы, диалог встаёт сразу.
Future<void> pumpIntake(
  WidgetTester tester,
  Widget child, {
  double textScale = 1,
  Size surfaceSize = intakeSurfaceSize,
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
      theme: AlgTheme.light(),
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
