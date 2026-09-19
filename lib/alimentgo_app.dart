import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';

/// Корневой виджет: локализация и пустой экран.
///
/// Язык один — ru; любая локаль устройства уходит на него ([AppLocale.resolve]).
/// Навигация и тема появятся с `modules/navigation` и китом
/// (`docs/followups.md` §2, §5).
///
/// [navigatorKey] общий с дебаг-оверлеем и HTTP-инспектором — они ходят
/// мимо навигации приложения. [builder] — оверлею дебаг-кнопки.
class AlimentgoApp extends StatelessWidget {
  const AlimentgoApp({this.navigatorKey, this.builder, super.key});

  final GlobalKey<NavigatorState>? navigatorKey;
  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: navigatorKey,
    debugShowCheckedModeBanner: false,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    localeListResolutionCallback: AppLocale.resolve,
    builder: builder,
    home: const Scaffold(),
  );
}

/// Корень на время пересоздания приложения: пока DI поднимается заново,
/// показываем пустой экран.
class AppRoot extends StatelessWidget {
  const AppRoot({required this.app, super.key});

  final Future<Widget> app;

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: app,
    builder: (context, snapshot) => switch (snapshot) {
      AsyncSnapshot(:final Widget data?) => data,
      AsyncSnapshot(hasError: true) => const _StartupFailedScreen(),
      _ => const ColoredBox(color: Colors.white),
    },
  );
}

/// Приложение не поднялось после рестарта. Строка здесь захардкожена
/// намеренно и навсегда: экран рисуется выше `MaterialApp`, `Localizations`
/// в дереве ещё нет и `context.locale` работать не может. Главное — чтобы
/// экран не остался пустым, а причина ушла в лог.
///
/// Цвета — стандартные: `Theme` выше `MaterialApp` нет, а своего кита
/// пока тоже (D23, D30).
class _StartupFailedScreen extends StatelessWidget {
  const _StartupFailedScreen();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Colors.white,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Text(
          'Не удалось перезапустить приложение.\nЗакройте и откройте его заново.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 16),
        ),
      ),
    ),
  );
}
