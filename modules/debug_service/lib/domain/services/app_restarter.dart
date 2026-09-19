/// Перезапуск приложения из дебаг-меню: чистая сессия, новый DI,
/// новые baseUrl и прокси — с первого запроса.
abstract interface class AppRestarter {
  Future<void> restart();
}
