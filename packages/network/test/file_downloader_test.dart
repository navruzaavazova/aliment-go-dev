import 'dart:typed_data';

import 'package:core_contracts/core_contracts.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';
import 'package:test/test.dart';

class _MockHttpClientAdapter extends Mock implements HttpClientAdapter {}

class _NoopLogger implements Logger {
  const _NoopLogger();

  @override
  void debug(String message) {}

  @override
  void info(String message) {}

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) {}
}

void main() {
  const url = 'https://files.test/doc.docx?sig=abc';

  late _MockHttpClientAdapter adapter;
  late FileDownloader downloader;

  setUpAll(() => registerFallbackValue(RequestOptions()));

  setUp(() {
    adapter = _MockHttpClientAdapter();
    downloader = FileDownloader(
      Dio()..httpClientAdapter = adapter,
      errorHandler: const NetworkErrorHandlerImpl(_NoopLogger()),
    );
  });

  test('отдаёт байты файла по абсолютной ссылке', () async {
    final bytes = Uint8List.fromList([80, 75, 3, 4, 0, 255]);
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromBytes(
        bytes,
        200,
        headers: {
          Headers.contentTypeHeader: [
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          ],
        },
      ),
    );

    final result = await downloader.download(url);

    expect(result, bytes);
    final request =
        verify(() => adapter.fetch(captureAny(), any(), any())).captured.single
            as RequestOptions;
    expect(request.uri.toString(), url);
    expect(request.responseType, ResponseType.bytes);
  });

  test('нет сети → NoConnectionFailure', () async {
    when(() => adapter.fetch(any(), any(), any())).thenThrow(
      DioException.connectionError(
        requestOptions: RequestOptions(path: url),
        reason: 'offline',
      ),
    );

    await expectLater(
      downloader.download(url),
      throwsA(isA<NoConnectionFailure>()),
    );
  });

  test('403 истёкшей ссылки → AppFailure, не байты', () async {
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString('expired', 403),
    );

    await expectLater(downloader.download(url), throwsA(isA<AppFailure>()));
  });

  test('5xx → NetworkFailure', () async {
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString('', 500),
    );

    await expectLater(
      downloader.download(url),
      throwsA(isA<NetworkFailure>()),
    );
  });

  test('отмена → RequestCancelledFailure', () async {
    final cancelToken = CancelToken()..cancel();
    when(() => adapter.fetch(any(), any(), any())).thenThrow(
      DioException.requestCancelled(
        requestOptions: RequestOptions(path: url),
        reason: 'cancelled',
      ),
    );

    await expectLater(
      downloader.download(url, cancelToken: cancelToken),
      throwsA(isA<RequestCancelledFailure>()),
    );
  });
}
