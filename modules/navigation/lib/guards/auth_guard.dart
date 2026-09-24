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
/// а после входа человек попадает на список дел.
///
/// Стоит на экранах с серверными данными (D51): ход `/turn`, с приходом
/// фич — S3, S8–S11. Анкета и ситуация открыты гостю; вход с S5 — через
/// стену аккаунта с возвратом на S5 (`AuthExit.back`), а не через гвард.
///
/// Второго входа гвард не кладёт: кнопки в ките дебаунса не имеют, и два
/// быстрых тапа по защищённому переходу дошли бы сюда дважды — человеку
/// пришлось бы дважды жать «назад» (то же правило, что у шитов,
/// `docs/code_rules/navigation.md`).
class AuthGuard extends AutoRouteGuard {
  const AuthGuard({required this._tokensService});

  final TokensService _tokensService;

  /// Жива ли сессия — та же проверка, что у перехода. Для экранов вне
  /// гвардов, которым нужно знать, гость ли человек (заглушка S2).
  Future<bool> hasSession() => _tokensService.hasLiveSession();

  @override
  Future<void> onNavigation(
    NavigationResolver resolver,
    StackRouter router,
  ) async {
    if (await _tokensService.hasLiveSession()) {
      resolver.next();

      return;
    }

    if (!router.stackData.any((route) => route.name == LoginRoute.name)) {
      unawaited(router.push(LoginRoute()));
    }

    resolver.next(false);
  }
}
