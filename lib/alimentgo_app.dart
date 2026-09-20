import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:navigation/navigation.dart';
import 'package:ui_kit/ui_kit.dart';

/// Корневой виджет: локализация, тема кита и граф маршрутов.
///
/// Язык один — ru; любая локаль устройства уходит на него ([AppLocale.resolve]).
/// Тема — [AlgTheme], светлая и тёмная по системе (D40).
///
/// Системные панели — прозрачные, иконки под яркость темы
/// ([AlgTheme.overlayStyle]): `AppBar`, который делал бы это сам, в ките нет.
///
/// [routerConfig] строится один раз и приходит из DI: пересборка конфига
/// на смене темы утащила бы за собой весь стек маршрутов. Ключ навигатора
/// живёт внутри роутера — дебаг-оверлей и HTTP-инспектор берут тот же
/// из DI и ходят мимо графа (D39). [builder] — оверлею дебаг-кнопки.
class AlimentgoApp extends StatelessWidget {
  const AlimentgoApp({required this.routerConfig, this.builder, super.key});

  final RouterConfig<UrlState> routerConfig;
  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    routerConfig: routerConfig,
    debugShowCheckedModeBanner: false,
    theme: AlgTheme.light(),
    darkTheme: AlgTheme.dark(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    localeListResolutionCallback: AppLocale.resolve,
    builder: (context, child) {
      final screen = AnnotatedRegion<SystemUiOverlayStyle>(
        value: AlgTheme.overlayStyle(Theme.of(context).brightness),
        child: child ?? const SizedBox.shrink(),
      );

      return builder?.call(context, screen) ?? screen;
    },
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
      // Фон на время старта — фон будущей темы: в тёмной системе белый
      // экран вспыхивал бы до первого кадра приложения. `Theme` выше
      // `MaterialApp` нет, поэтому константы `AlgColors` (см. их doc).
      _ => ColoredBox(
        color: MediaQuery.maybePlatformBrightnessOf(context) == Brightness.dark
            ? AlgColors.dark.background
            : AlgColors.light.background,
      ),
    },
  );
}

/// Приложение не поднялось после рестарта. Строка здесь захардкожена
/// намеренно и навсегда: экран рисуется выше `MaterialApp`, `Localizations`
/// в дереве ещё нет и `context.locale` работать не может. Главное — чтобы
/// экран не остался пустым, а причина ушла в лог.
///
/// Цвета — стандартные, а не `AlgColors`: `Theme` выше `MaterialApp` нет,
/// а экран должен нарисоваться, даже если сломался сам кит (D40).
class _StartupFailedScreen extends StatelessWidget {
  const _StartupFailedScreen();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    // alg-ignore: выше MaterialApp темы нет
    color: Colors.white,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: Text(
          'Не удалось перезапустить приложение.\nЗакройте и откройте его заново.',
          textAlign: TextAlign.center,
          // alg-ignore: выше MaterialApp темы нет
          style: TextStyle(color: Colors.black87, fontSize: 16),
        ),
      ),
    ),
  );
}
