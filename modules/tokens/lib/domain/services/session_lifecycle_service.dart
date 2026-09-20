/// Реакция приложения на завершение сессии (refresh-токен мёртв).
///
/// Реализация живёт в `modules/navigation` (`SessionExpiredHandler`): она
/// собирает стек заново со входа. Модуль токенов знает только контракт —
/// про граф роутов ему знать нечего.
abstract interface class SessionLifecycleService {
  Future<void> onSessionExpired();
}
