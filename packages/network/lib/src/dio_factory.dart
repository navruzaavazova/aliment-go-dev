import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:network/src/network_config.dart';

/// Единственное место создания [Dio]. Приложение регистрирует результат в DI.
///
/// [interceptors] добавляются до логгера, чтобы в лог попадали их заголовки.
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

  dio.interceptors.addAll([
    ...interceptors,
    if (config.isDebug)
      LogInterceptor(requestBody: true, responseBody: true, logPrint: _log),
  ]);

  return dio;
}

void _log(Object object) => developer.log('$object', name: 'network');
