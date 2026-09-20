import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/navigation_motion.dart';

/// Переходы между экранами графа: «фейд-через» без просвета фона и въезд
/// снизу для экранов поверх текущего.
///
/// Уходящий экран стоит непрозрачным весь переход, входящий проявляется
/// поверх него — иначе посередине кроссфейда проступает фон `Navigator`.
abstract final class RootTransitions {
  /// Входящий корневой экран: проявляется поверх уходящего.
  static Route<T> fadeIn<T>(
    BuildContext context,
    Widget child,
    AutoRoutePage<T> page,
  ) {
    final duration = NavigationMotion.rootFadeOf(context);

    return PageRouteBuilder<T>(
      settings: page,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (_, _, _) => child,
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        // `drive`, а не `CurvedAnimation`: последний подписывается на
        // родительскую анимацию и требует своего `dispose`, а звать его
        // в билдере роута некому (`docs/code_rules/navigation.md`).
        opacity: animation.drive(
          CurveTween(curve: NavigationMotion.rootFadeCurve),
        ),
        child: child,
      ),
    );
  }

  /// Экран поверх текущего: въезжает снизу, уходит вниз.
  ///
  /// При «уменьшить движение» въезда нет — короткий фейд: слайд на весь
  /// экран и есть то движение, которое просят убрать.
  static Route<T> slideUp<T>(
    BuildContext context,
    Widget child,
    AutoRoutePage<T> page,
  ) {
    final isReduced = MediaQuery.disableAnimationsOf(context);
    final duration = NavigationMotion.slideUpOf(context);

    return PageRouteBuilder<T>(
      settings: page,
      fullscreenDialog: true,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (_, _, _) => child,
      transitionsBuilder: (_, animation, _, child) => isReduced
          ? FadeTransition(
              opacity: animation.drive(
                CurveTween(curve: NavigationMotion.rootFadeCurve),
              ),
              child: child,
            )
          : SlideTransition(
              position: animation.drive(
                Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).chain(CurveTween(curve: NavigationMotion.slideUpCurve)),
              ),
              child: child,
            ),
    );
  }

  /// Уходящий стартовый экран: держится непрозрачным ровно столько, сколько
  /// проявляется входящий, и снимается в конце.
  ///
  /// Входа у него нет: это первый экран запуска, ему неоткуда проявляться.
  static Route<T> holdOut<T>(
    BuildContext context,
    Widget child,
    AutoRoutePage<T> page,
  ) => PageRouteBuilder<T>(
    settings: page,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: NavigationMotion.rootFadeOf(context),
    pageBuilder: (_, _, _) => child,
  );
}
