import 'dart:async';

import 'package:dio/dio.dart';

/// Ставит в каждый запрос версию контракта приложения — `X-Contract-Version` —
/// и передаёт вердикт сервера в [UpgradeRequiredSignal] (D70):
/// `426 upgrade_required` — нужно обновиться, любой другой ответ — версию
/// приняли. Без ответа (нет сети) вердикта нет.
///
/// Ошибку не глотает: `426` идёт дальше по цепочке и становится
/// `UpgradeRequiredFailure` в `NetworkErrorHandler` вызвавшего data source.
/// Сигнал — отдельно, потому что блок обновления один на приложение,
/// а запросов, которые его поднимут, — сколько угодно.
class ContractVersionInterceptor extends Interceptor {
  const ContractVersionInterceptor({
    required this.version,
    required this.signal,
  });

  static const String headerName = 'X-Contract-Version';
  static const int upgradeRequiredStatus = 426;

  /// Версия контракта, с которой собрано приложение.
  final String version;
  final UpgradeRequiredSignal signal;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.headers[headerName] = version;
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    signal.accept();
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final statusCode = err.response?.statusCode;
    if (statusCode == upgradeRequiredStatus) {
      signal.raise();
    } else if (statusCode != null) {
      // Сервер ответил ошибкой фичи — значит, версию он сверил и принял.
      signal.accept();
    }

    handler.next(err);
  }
}

/// Вердикт сервера о версии контракта (D70). Один на процесс: его ставят
/// интерцепторы всех `Dio`, слушает блок обновления.
///
/// [changes] срабатывает только на смене вердикта: параллельные `426`
/// или поток `200` слушателю не нужны. До первого ответа вердикта нет —
/// первый же ответ, каким бы он ни был, приходит событием.
class UpgradeRequiredSignal {
  final StreamController<bool> _controller = StreamController<bool>.broadcast(
    sync: true,
  );

  bool? _isRequired;

  /// Последний вердикт: `true` — `426`, `false` — версию приняли,
  /// `null` — ответов ещё не было.
  bool? get isRequired => _isRequired;

  /// Смена вердикта: `true` — нужно обновиться.
  Stream<bool> get changes => _controller.stream;

  void raise() => _set(true);

  void accept() => _set(false);

  void _set(bool isRequired) {
    if (_isRequired == isRequired) return;

    _isRequired = isRequired;
    _controller.add(isRequired);
  }
}
