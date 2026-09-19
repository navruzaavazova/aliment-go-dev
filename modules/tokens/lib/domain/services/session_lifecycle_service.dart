/// Реакция приложения на завершение сессии (refresh-токен мёртв).
///
/// Реализация с навигацией на экран логина появится в задаче авторизации;
/// до неё в DI живёт логирующая заглушка.
abstract interface class SessionLifecycleService {
  Future<void> onSessionExpired();
}
