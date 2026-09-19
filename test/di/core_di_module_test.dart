import 'package:alimentgo/di/core_di_module.dart';
import 'package:common_base/di.dart';
import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network/network.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokens/tokens.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late CoreDiModule module;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    module = CoreDiModule(
      apiBaseUrl: 'https://api.test',
      isLoggingEnabled: false,
    );
    await BaseDiModule.initDi(module);
  });

  tearDown(BaseDiModule.resetDi);

  group('CoreDiModule', () {
    test('поднимает сеть, storage и токены', () {
      expect(module.get<RestClientService>(), isA<RestClientService>());
      expect(module.get<TokensService>(), isA<TokensService>());
      expect(module.get<LocalStorage>(), isA<LocalStorage>());
      expect(module.get<NetworkConfig>().baseUrl, 'https://api.test');
    });

    test('Dio несёт AuthInterceptor и AcceptLanguageInterceptor', () {
      final interceptors = module.get<Dio>().interceptors;

      expect(interceptors.whereType<AuthInterceptor>(), hasLength(1));
      expect(interceptors.whereType<AcceptLanguageInterceptor>(), hasLength(1));
      expect(interceptors.whereType<LogInterceptor>(), isEmpty);
    });

    test('Accept-Language всегда ru', () {
      final options = RequestOptions(path: '/api/v1/cases');

      module.get<AcceptLanguageInterceptor>().onRequest(
        options,
        RequestInterceptorHandler(),
      );

      expect(options.headers[AcceptLanguageInterceptor.headerName], 'ru');
    });
  });
}
