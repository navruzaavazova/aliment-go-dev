import 'package:tokens/domain/entities/auth_token.dart';

/// Работа с парой auth-токенов.
abstract interface class TokensService {
  /// Текущая пара. Токенов нет — [AuthToken.empty].
  Future<AuthToken> getAuthToken();

  /// Жива ли сессия: пара полна ([AuthToken.isComplete]), чтение уложилось
  /// в таймаут и не упало.
  ///
  /// **Единственная политика проверки сессии на клиенте** — её зовут и сплеш,
  /// и `AuthGuard` (D34). Своих проверок поверх [getAuthToken] они не заводят:
  /// две политики чтения разъезжаются, и экран с гвардом начинают отвечать
  /// по-разному. Ошибка и таймаут — это «сессии нет» плюс запись в лог:
  /// пустить дальше по сбою чтения хуже, чем лишний раз показать авторизацию.
  Future<bool> hasLiveSession();

  /// Сохранить пару. Точка входа фичи авторизации после логина.
  Future<void> saveAuthToken(AuthToken token);

  /// Обновить пару по refresh-токену. Single-flight: параллельные вызовы
  /// ждут один общий запрос. Бросает `UnauthorizedFailure`, если refresh-токена
  /// нет или сервер его не принял (storage при этом уже очищен).
  Future<void> refreshTokens();

  /// Очистить пару (logout, мёртвая сессия).
  Future<void> clear();
}
