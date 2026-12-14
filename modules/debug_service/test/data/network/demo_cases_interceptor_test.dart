import 'package:debug_service/data/network/demo_cases_interceptor.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

class _MockDebugConfigStorage extends Mock implements DebugConfigStorage {}

class _MockRequestHandler extends Mock implements RequestInterceptorHandler {}

void main() {
  late _MockDebugConfigStorage storage;
  late _MockRequestHandler handler;

  setUpAll(() => registerFallbackValue(RequestOptions()));

  setUp(() {
    storage = _MockDebugConfigStorage();
    handler = _MockRequestHandler();
    when(storage.read).thenReturn(const DebugConfig());
  });

  RequestOptions send({required bool isEnabled}) {
    final options = RequestOptions(path: '/api/v1/cases');
    DemoCasesInterceptor(
      storage: storage,
      isEnabled: isEnabled,
    ).onRequest(options, handler);

    return options;
  }

  group('DemoCasesInterceptor', () {
    test('демо-дела видны — X-Demo-Cases: on', () {
      final options = send(isEnabled: true);

      expect(options.headers[DemoCasesInterceptor.headerName], 'on');
      verify(() => handler.next(options)).called(1);
    });

    test('демо-дела скрыты — X-Demo-Cases: off', () {
      when(storage.read).thenReturn(const DebugConfig(showDemoCases: false));

      final options = send(isEnabled: true);

      expect(options.headers[DemoCasesInterceptor.headerName], 'off');
    });

    test('выбор читается на каждый запрос, без пересоздания', () {
      final interceptor = DemoCasesInterceptor(
        storage: storage,
        isEnabled: true,
      );
      final first = RequestOptions(path: '/api/v1/cases');
      final second = RequestOptions(path: '/api/v1/cases');

      interceptor.onRequest(first, handler);
      when(storage.read).thenReturn(const DebugConfig(showDemoCases: false));
      interceptor.onRequest(second, handler);

      expect(first.headers[DemoCasesInterceptor.headerName], 'on');
      expect(second.headers[DemoCasesInterceptor.headerName], 'off');
    });

    test('без дебага или в prod заголовка нет, запрос идёт дальше', () {
      final options = send(isEnabled: false);

      expect(
        options.headers.containsKey(DemoCasesInterceptor.headerName),
        isFalse,
      );
      verifyNever(storage.read);
      verify(() => handler.next(options)).called(1);
    });
  });
}
