import 'package:network/network.dart';
import 'package:test/test.dart';

void main() {
  group('AcceptLanguageInterceptor', () {
    RequestOptions runWith(String code) {
      final interceptor = AcceptLanguageInterceptor(languageCode: () => code);
      final options = RequestOptions(path: '/api/v1/cases');

      interceptor.onRequest(options, RequestInterceptorHandler());

      return options;
    }

    test('язык интерфейса уходит заголовком', () {
      expect(runWith('en').headers[AcceptLanguageInterceptor.headerName], 'en');
    });

    test('поставщик спрашивается на каждом запросе', () {
      final codes = <String>['ru', 'en'];
      final interceptor = AcceptLanguageInterceptor(
        languageCode: () => codes.removeAt(0),
      );
      final first = RequestOptions(path: '/api/v1/cases');
      final second = RequestOptions(path: '/api/v1/cases/1');

      interceptor
        ..onRequest(first, RequestInterceptorHandler())
        ..onRequest(second, RequestInterceptorHandler());

      // Язык меняется в рантайме — перехватчик при этом не пересоздаётся.
      expect(first.headers[AcceptLanguageInterceptor.headerName], 'ru');
      expect(second.headers[AcceptLanguageInterceptor.headerName], 'en');
    });

    test('пустой код заголовок не добавляет', () {
      expect(
        runWith('').headers.containsKey(AcceptLanguageInterceptor.headerName),
        isFalse,
      );
    });
  });
}
