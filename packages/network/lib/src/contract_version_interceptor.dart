import 'dart:async';

import 'package:dio/dio.dart';

/// Ставит в каждый запрос версию контракта приложения — `X-Contract-Version` —
/// и сообщает в [UpgradeRequiredSignal], когда сервер ответил
/// `426 upgrade_required` (D70).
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
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == upgradeRequiredStatus) signal.raise();

    handler.next(err);
  }
}

/// Сервер требует обновить приложение (`426`, D70). Один на процесс:
/// его поднимают интерцепторы всех `Dio`, слушает блок обновления.
///
/// Поднимается один раз: обратно без обновления приложения пути нет,
/// и повторные `426` от параллельных запросов слушателю не нужны.
class UpgradeRequiredSignal {
  final StreamController<void> _controller = StreamController<void>.broadcast(
    sync: true,
  );

  bool _isRaised = false;

  /// Был ли `426` за время жизни процесса.
  bool get isRaised => _isRaised;

  /// Срабатывает один раз — на первом `426`.
  Stream<void> get raised => _controller.stream;

  void raise() {
    if (_isRaised) return;

    _isRaised = true;
    _controller.add(null);
  }
}
