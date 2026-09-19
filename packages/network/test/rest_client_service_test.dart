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
  late _MockHttpClientAdapter adapter;
  late Dio dio;
  late RestClientService client;

  setUpAll(() => registerFallbackValue(RequestOptions()));

  setUp(() {
    adapter = _MockHttpClientAdapter();
    dio = Dio(BaseOptions(baseUrl: 'https://api.test'))
      ..httpClientAdapter = adapter;
    client = RestClientService(
      dio,
      errorHandler: NetworkErrorHandlerImpl(_NoopLogger()),
    );
  });

  void stubResponse(
    int statusCode,
    String body, {
    String contentType = Headers.jsonContentType,
  }) {
    when(() => adapter.fetch(any(), any(), any())).thenAnswer(
      (_) async => ResponseBody.fromString(
        body,
        statusCode,
        headers: {
          Headers.contentTypeHeader: [contentType],
        },
      ),
    );
  }

  RequestOptions capturedRequest() =>
      verify(() => adapter.fetch(captureAny(), any(), any())).captured.single
          as RequestOptions;

  test('get с парсером возвращает модель', () async {
    stubResponse(200, '{"id": 1}');

    final result = await client.get(
      '/items/1',
      params: {'expand': 'owner'},
      parser: ObjectParser((json) => json['id'] as int),
    );

    expect(result, 1);
    final request = capturedRequest();
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'https://api.test/items/1?expand=owner');
  });

  test('без парсера возвращает сырые данные', () async {
    stubResponse(200, '{"id": 1}');

    final result = await client.get<Map<String, dynamic>>('/items/1');

    expect(result, {'id': 1});
  });

  test('post передаёт body', () async {
    stubResponse(201, '{}');

    await client.post<Map<String, dynamic>>('/items', body: {'name': 'drill'});

    final request = capturedRequest();
    expect(request.method, 'POST');
    expect(request.data, {'name': 'drill'});
  });

  test('delete передаёт body', () async {
    stubResponse(200, '{}');

    await client.delete<Map<String, dynamic>>(
      '/items/1',
      body: {'reason': 'x'},
    );

    expect(capturedRequest().data, {'reason': 'x'});
  });

  test('4xx → ServerFailure<ServerError>', () async {
    stubResponse(404, '{"detail": "Not found"}');

    await expectLater(
      client.get<Map<String, dynamic>>('/items/1'),
      throwsA(
        const ServerFailure<ServerError>(
          model: ServerError(message: 'Not found'),
          statusCode: 404,
        ),
      ),
    );
  });

  test('5xx → NetworkInfraFailure', () async {
    stubResponse(
      500,
      'Internal Server Error',
      contentType: Headers.textPlainContentType,
    );

    await expectLater(
      client.get<Map<String, dynamic>>('/items/1'),
      throwsA(const NetworkInfraFailure(statusCode: 500)),
    );
  });

  test('не-JSON тело с JSON content-type → ParseFailure', () async {
    stubResponse(200, '<html>oops</html>');

    await expectLater(
      client.get<Map<String, dynamic>>('/items/1'),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('ошибка парсера → ParseFailure', () async {
    stubResponse(200, '{"id": "one"}');

    await expectLater(
      client.get('/items/1', parser: ObjectParser((json) => json['id'] as int)),
      throwsA(isA<ParseFailure>()),
    );
  });

  test('сетевая ошибка адаптера → NoConnectionFailure', () async {
    when(() => adapter.fetch(any(), any(), any())).thenThrow(
      DioException.connectionError(
        requestOptions: RequestOptions(),
        reason: 'offline',
      ),
    );

    await expectLater(
      client.get<Map<String, dynamic>>('/items/1'),
      throwsA(const NoConnectionFailure()),
    );
  });

  test('несовпадение типа без парсера → ParseFailure', () async {
    stubResponse(200, '[1, 2]');

    await expectLater(
      client.get<Map<String, dynamic>>('/items'),
      throwsA(isA<ParseFailure>()),
    );
  });

  test(
    'известное ограничение: битый JSON на 4xx → ParseFailure без статуса',
    () async {
      stubResponse(401, '<html>Unauthorized</html>');

      await expectLater(
        client.get<Map<String, dynamic>>('/login'),
        throwsA(isA<ParseFailure>()),
      );
    },
  );
}
