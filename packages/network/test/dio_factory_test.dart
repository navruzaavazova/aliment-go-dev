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
    });

    test('подключает переданные перехватчики', () {
      final marker = _MarkerInterceptor();

      final dio = createDio(
        const NetworkConfig(baseUrl: 'https://api.test'),
        interceptors: [marker],
      );

      expect(dio.interceptors, contains(marker));
    });

    test('HTTP-логгера нет: заголовки с токеном и тела с ПДн не пишутся', () {
      final dio = createDio(const NetworkConfig(baseUrl: 'https://api.test'));

      expect(dio.interceptors.whereType<LogInterceptor>(), isEmpty);
    });
  });
}
