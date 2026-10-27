/// Сетевой слой: `Dio` через `createDio`, `RestClientService`, парсеры,
/// маппинг ошибок в `AppFailure`, `ServerError` в формате FastAPI,
/// `FileDownloader` — байты файла по подписанной ссылке.
///
/// `dio` реэкспортируется: `Options`, `CancelToken`, `Interceptor` нужны
/// data-source'ам и приложению, отдельная зависимость на dio им не нужна.
library;

export 'package:dio/dio.dart';

export 'src/accept_language_interceptor.dart';
export 'src/contract_version_interceptor.dart';
export 'src/data_parser.dart';
export 'src/dio_factory.dart';
export 'src/extended_error.dart';
export 'src/file_downloader.dart';
export 'src/network_config.dart';
export 'src/network_error_handler.dart';
export 'src/network_error_handler_impl.dart';
export 'src/rest_client_service.dart';
export 'src/rest_response.dart';
export 'src/server_error.dart';
