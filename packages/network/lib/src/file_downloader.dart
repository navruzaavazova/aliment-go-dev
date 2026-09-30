import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:network/src/network_error_handler.dart';

/// Скачивает файл по подписанной ссылке целиком в память (D56).
///
/// [Dio] — отдельный от API: без `AuthInterceptor` и base URL. Ссылка ведёт
/// на внешний хост хранилища, токен приложения туда не уходит. Ссылку
/// не храним и не логируем с query — в ней подпись (логирует только
/// [NetworkErrorHandler], адрес без query).
class FileDownloader {
  const FileDownloader(this._client, {required this._errorHandler});

  final Dio _client;
  final NetworkErrorHandler _errorHandler;

  /// Байты файла по абсолютному [url]. Ошибки — `AppFailure` через
  /// [NetworkErrorHandler]: нет сети, 4xx/5xx, отмена по [cancelToken].
  Future<Uint8List> download(String url, {CancelToken? cancelToken}) =>
      _errorHandler.tryCall(() async {
        final response = await _client.get<List<int>>(
          url,
          options: Options(responseType: ResponseType.bytes),
          cancelToken: cancelToken,
        );
        final data = response.data ?? const <int>[];

        return data is Uint8List ? data : Uint8List.fromList(data);
      });
}
