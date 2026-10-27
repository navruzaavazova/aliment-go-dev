import 'package:auto_route/auto_route.dart';

/// Вход после истёкшей сессии (D70): чья почта и куда вернуться.
///
/// Аргумент роута входа, а не состояние в DI: стек жив только в памяти
/// процесса, вместе с роутом. Процесс убит — стека нет, вход ведёт на старт.
class SessionExpiry {
  const SessionExpiry({this.email, this.stack = const <PageRouteInfo>[]});

  /// Почта аккаунта истёкшей сессии — подставляется в поле; `null` —
  /// неизвестна. ПДн.
  final String? email;

  /// Стек на момент 401 без экранов входа. Пусто — возвращаться некуда.
  final List<PageRouteInfo> stack;
}
