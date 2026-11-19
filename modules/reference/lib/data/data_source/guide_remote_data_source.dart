import 'dart:typed_data';

import 'package:network/network.dart';
import 'package:reference/data/reference_urls.dart';

/// Remote-вызов справочного файла клиента (AG-0047, D83). Ошибки —
/// `AppFailure` из `NetworkErrorHandler` (D42).
abstract interface class GuideRemoteDataSource {
  /// `GET` [ReferenceUrls.guide] — байты PDF.
  Future<Uint8List> download(String guideId);
}

/// Через [FileDownloader]: файл без ПДн и один на всех — эндпоинт без
/// авторизации (`security: []`), токен не нужен, байты не льются в лог
/// HTTP. Адрес — абсолютный: у клиента файлов нет base URL.
class GuideRemoteDataSourceImpl implements GuideRemoteDataSource {
  const GuideRemoteDataSourceImpl({
    required this._downloader,
    required this._baseUrl,
  });

  final FileDownloader _downloader;

  /// Адрес API — тот же, что у `RestClientService` (`NetworkConfig.baseUrl`).
  final String _baseUrl;

  @override
  Future<Uint8List> download(String guideId) =>
      _downloader.download('$_baseUrl${ReferenceUrls.guide(guideId)}');
}
