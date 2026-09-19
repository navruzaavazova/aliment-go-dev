import 'package:dio/dio.dart';
import 'package:network/src/network_config.dart';

/// Единственное место создания [Dio]. Приложение регистрирует результат в DI.
///
/// HTTP-логгера нет намеренно: в заголовках токены, в телах — персональные
/// данные, а они не логируются ни в каком режиме (CLAUDE.md, запреты 2 и 8).
/// Упавшие запросы пишет `NetworkErrorHandlerImpl` — без тел и query.
/// HTTP-инспектор вернётся с `debug_service` после ⏳ Q21.
Dio createDio(
  NetworkConfig config, {
  List<Interceptor> interceptors = const [],
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
    ),
  );

  dio.interceptors.addAll(interceptors);

  return dio;
}
