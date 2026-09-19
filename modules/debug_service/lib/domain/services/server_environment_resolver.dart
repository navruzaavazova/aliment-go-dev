/// Адрес сервера для текущего запуска: сохранённый выбор — только там,
/// где дебаг доступен, иначе всегда пресет флейвора.
abstract interface class ServerEnvironmentResolver {
  String resolveBaseUrl();
}
