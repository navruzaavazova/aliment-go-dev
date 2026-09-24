// ignore_for_file: number-of-parameters, сигнатуры повторяют параметры Dio: тонкая обёртка
import 'dart:async';

import 'package:dio/dio.dart';
import 'package:network/src/data_parser.dart';
import 'package:network/src/extended_error.dart';
import 'package:network/src/network_error_handler.dart';
import 'package:network/src/rest_response.dart';

/// Обёртка над [Dio] для data-source'ов: единый вызов, парсер ответа,
/// все ошибки — через [NetworkErrorHandler] в `AppFailure`.
///
/// Регистрируется в DI один раз. Интерцепторы добавляются при создании
/// клиента — в `createDio`, единственном месте (конструктор сервиса общий
/// `Dio` не мутирует).
class RestClientService {
  const RestClientService(this._client, {required this._errorHandler});

  final Dio _client;
  final NetworkErrorHandler _errorHandler;

  Future<T> get<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) => _request(
    () => _client.get<Object?>(
      url,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
    ),
    parser: parser,
  );

  /// `GET` с заголовками ответа — когда одного тела мало (серверное время
  /// в поллинге хода, AG-0013). Ошибки маппятся как у [get].
  Future<RestResponse<T>> getResponse<T>(
    String url, {
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) => _requestResponse(
    () => _client.get<Object?>(
      url,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
    ),
    parser: parser,
  );

  Future<T> post<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) => _request(
    () => _client.post<Object?>(
      url,
      data: body,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    ),
    parser: parser,
  );

  Future<T> put<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) => _request(
    () => _client.put<Object?>(
      url,
      data: body,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    ),
    parser: parser,
  );

  Future<T> patch<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    DataParser<T>? parser,
  }) => _request(
    () => _client.patch<Object?>(
      url,
      data: body,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
    ),
    parser: parser,
  );

  Future<T> delete<T>(
    String url, {
    Object? body,
    Map<String, dynamic>? params,
    Options? options,
    CancelToken? cancelToken,
    DataParser<T>? parser,
  }) => _request(
    () => _client.delete<Object?>(
      url,
      data: body,
      queryParameters: params,
      options: options,
      cancelToken: cancelToken,
    ),
    parser: parser,
  );

  Future<T> _request<T>(
    Future<Response<Object?>> Function() request, {
    required DataParser<T>? parser,
  }) async => (await _requestResponse(request, parser: parser)).data;

  Future<RestResponse<T>> _requestResponse<T>(
    Future<Response<Object?>> Function() request, {
    required DataParser<T>? parser,
  }) => _errorHandler.tryCall<RestResponse<T>>(() async {
    final response = await request();

    return RestResponse<T>(
      data: _parse(response.data, parser),
      headers: response.headers.map,
    );
  });

  T _parse<T>(Object? data, DataParser<T>? parser) {
    if (parser != null) return parser.parse(data);

    try {
      return data as T;
    } catch (e, stackTrace) {
      // Несовпадение типа ответа — та же ошибка разбора, что и в парсерах.
      throw ParseError(e, stackTrace);
    }
  }
}
