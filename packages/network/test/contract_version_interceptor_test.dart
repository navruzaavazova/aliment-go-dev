import 'dart:typed_data';

import 'package:network/network.dart';
import 'package:test/test.dart';

/// Отвечает [statusCode] и запоминает заголовки последнего запроса.
class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.statusCode);

  final int statusCode;
  Map<String, dynamic>? lastHeaders;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastHeaders = options.headers;

    return ResponseBody.fromString('{}', statusCode);
  }

  @override
  void close({bool force = false}) {}
}

/// Сети нет: запрос падает до ответа сервера.
class _OfflineAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => throw DioException.connectionError(
    requestOptions: options,
    reason: 'offline',
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  late UpgradeRequiredSignal signal;

  setUp(() => signal = UpgradeRequiredSignal());

  ({Dio dio, _StatusAdapter adapter}) dioAnswering(int statusCode) {
    final adapter = _StatusAdapter(statusCode);
    final dio = Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(
        ContractVersionInterceptor(version: '0.1', signal: signal),
      );

    return (dio: dio, adapter: adapter);
  }

  group('ContractVersionInterceptor', () {
    test('версия контракта уходит заголовком', () async {
      final (:dio, :adapter) = dioAnswering(200);

      await dio.get<Object?>('https://example.test/api/v1/cases');

      expect(
        adapter.lastHeaders?[ContractVersionInterceptor.headerName],
        '0.1',
      );
    });

    test('426 — нужно обновиться, ошибка идёт дальше', () async {
      final (:dio, adapter: _) = dioAnswering(426);

      await expectLater(
        dio.get<Object?>('https://example.test/api/v1/cases'),
        throwsA(
          isA<DioException>().having(
            (e) => e.response?.statusCode,
            'statusCode',
            426,
          ),
        ),
      );
      expect(signal.isRequired, isTrue);
    });

    test('успешный ответ — версию приняли', () async {
      signal.raise();
      final (:dio, adapter: _) = dioAnswering(200);

      await dio.get<Object?>('https://example.test/api/v1/cases');

      expect(signal.isRequired, isFalse);
    });

    test('ошибка фичи — тоже вердикт «приняли»', () async {
      for (final status in [401, 409, 500]) {
        signal.raise();
        final (:dio, adapter: _) = dioAnswering(status);

        await expectLater(
          dio.get<Object?>('https://example.test/api/v1/cases'),
          throwsA(isA<DioException>()),
        );
        expect(signal.isRequired, isFalse, reason: '$status');
      }
    });

    test('без ответа вердикта нет', () async {
      final dio = Dio()
        ..httpClientAdapter = _OfflineAdapter()
        ..interceptors.add(
          ContractVersionInterceptor(version: '0.1', signal: signal),
        );

      await expectLater(
        dio.get<Object?>('https://example.test/api/v1/cases'),
        throwsA(isA<DioException>()),
      );
      expect(signal.isRequired, isNull);
    });
  });

  group('UpgradeRequiredSignal', () {
    test('событие — только на смене вердикта', () {
      final events = <bool>[];
      signal.changes.listen(events.add);

      signal
        ..raise()
        ..raise()
        ..accept()
        ..accept()
        ..raise();

      expect(events, [true, false, true]);
    });

    test('первый ответ приходит событием, даже «приняли»', () {
      final events = <bool>[];
      signal.changes.listen(events.add);

      signal.accept();

      expect(events, [false]);
    });
  });
}
