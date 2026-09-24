/// Ответ с заголовками — для вызовов, которым нужно не только тело.
///
/// Первый такой случай — серверное время (`Date`) в поллинге хода: порог
/// «дольше обычного» на S6 считается по часам сервера, а не устройства
/// (AG-0013). Обычные вызовы берут тело напрямую, без обёртки.
class RestResponse<T> {
  const RestResponse({required this.data, required this.headers});

  final T data;

  /// Как отдал `Dio`: имена в нижнем регистре, значения — списком.
  final Map<String, List<String>> headers;

  /// Первое значение заголовка [name] без учёта регистра; нет — `null`.
  String? header(String name) => headers[name.toLowerCase()]?.firstOrNull;
}
