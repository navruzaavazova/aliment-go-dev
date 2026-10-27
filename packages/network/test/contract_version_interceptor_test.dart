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

    test('426 поднимает сигнал, ошибка идёт дальше', () async {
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
      expect(signal.isRaised, isTrue);
    });

    test('прочие ошибки сигнал не трогают', () async {
      for (final status in [401, 409, 500]) {
        final (:dio, adapter: _) = dioAnswering(status);

        await expectLater(
          dio.get<Object?>('https://example.test/api/v1/cases'),
          throwsA(isA<DioException>()),
        );
      }

      expect(signal.isRaised, isFalse);
    });
  });

  group('UpgradeRequiredSignal', () {
    test('срабатывает один раз на несколько 426', () {
      final events = <void>[];
      signal.raised.listen(events.add);

      signal
        ..raise()
        ..raise();

      expect(events, hasLength(1));
      expect(signal.isRaised, isTrue);
    });
  });
}
