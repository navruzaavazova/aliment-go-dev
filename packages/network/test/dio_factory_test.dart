import 'package:network/network.dart';
import 'package:test/test.dart';

class _MarkerInterceptor extends Interceptor {}

void main() {
  group('createDio', () {
    test('переносит настройки NetworkConfig в BaseOptions', () {
      final dio = createDio(
        const NetworkConfig(
          baseUrl: 'https://api.test',
          connectTimeout: Duration(seconds: 5),
          receiveTimeout: Duration(seconds: 6),
          sendTimeout: Duration(seconds: 7),
        ),
      );

      expect(dio.options.baseUrl, 'https://api.test');
      expect(dio.options.connectTimeout, const Duration(seconds: 5));
      expect(dio.options.receiveTimeout, const Duration(seconds: 6));
      expect(dio.options.sendTimeout, const Duration(seconds: 7));
      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
    });

    test('isDebug: LogInterceptor добавлен после пользовательских', () {
      final marker = _MarkerInterceptor();

      final dio = createDio(
        const NetworkConfig(baseUrl: 'https://api.test', isDebug: true),
        interceptors: [marker],
      );

      // containsAllInOrder, а не сравнение индексов: indexOf(marker) == -1
      // тоже меньше индекса логгера, и потерянный перехватчик прошёл бы.
      expect(
        dio.interceptors,
        containsAllInOrder(<Object>[marker, isA<LogInterceptor>()]),
      );
    });

    test('logBodies: false — логгер без тел запроса и ответа', () {
      final dio = createDio(
        const NetworkConfig(baseUrl: '', isDebug: true),
        logBodies: false,
      );

      final logger = dio.interceptors.whereType<LogInterceptor>().single;
      expect(logger.requestBody, isFalse);
      expect(logger.responseBody, isFalse);
    });
  });
}
