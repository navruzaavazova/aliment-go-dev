import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:tokens/tokens.dart';

/// Второй рубеж после старта: на защищённый роут без живой сессии не пускаем.
///
/// Старт решает, куда вести при запуске; гвард закрывает всё остальное —
/// переход из кода, мёртвую сессию, будущий дип-линк. Проверку оба берут
/// одну и ту же ([TokensService.hasLiveSession]): там же живут таймаут
/// чтения, обработка сбоя хранилища и лог.
///
/// Без сессии вход встаёт поверх, а сама навигация отменяется
/// (`push` + `next(false)` — так же устроена штатная фабрика
/// `AutoRouteGuard.redirect`): «назад» возвращает туда, откуда пришли,
/// а после входа человек попадает на список дел. Возврат «на то же место»
/// (`redirectUntil` с колбэком в аргументах роута) появится вместе
/// с настоящими защищёнными экранами — сейчас гвард стоит на заглушке
/// анкеты.
class AuthGuard extends AutoRouteGuard {
  const AuthGuard({required this._tokensService});

  final TokensService _tokensService;

  @override
  Future<void> onNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    if (await _tokensService.hasLiveSession()) {
      resolver.next();

      return;
    }

    unawaited(router.push(const LoginRoute()));
    resolver.next(false);
  }
}
