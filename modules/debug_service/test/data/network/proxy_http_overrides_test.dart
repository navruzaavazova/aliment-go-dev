import 'dart:io';

import 'package:debug_service/data/network/noop_http_inspector.dart';
import 'package:debug_service/data/network/proxy_http_overrides.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const enabledConfig = DebugConfig(
    isProxyEnabled: true,
    proxyAddress: '10.0.2.2:8888',
  );

  tearDown(() => HttpOverrides.global = null);

  group('ProxyHttpOverrides.apply', () {
    test('дебаг доступен и прокси включён — overrides установлены', () {
      ProxyHttpOverrides.apply(enabledConfig, isDebugAvailable: true);

      expect(HttpOverrides.current, isA<ProxyHttpOverrides>());
    });

    test(
      'дебаг недоступен — overrides не ставятся даже с включённым прокси',
      () {
        ProxyHttpOverrides.apply(enabledConfig, isDebugAvailable: false);

        expect(HttpOverrides.current, isNull);
      },
    );

    test('прокси выключен — прошлые overrides сбрасываются', () {
      ProxyHttpOverrides.apply(enabledConfig, isDebugAvailable: true);

      ProxyHttpOverrides.apply(const DebugConfig(), isDebugAvailable: true);

      expect(HttpOverrides.current, isNull);
    });

    test('невалидный адрес — overrides не ставятся', () {
      ProxyHttpOverrides.apply(
        const DebugConfig(isProxyEnabled: true, proxyAddress: '127.0.0.1'),
        isDebugAvailable: true,
      );

      expect(HttpOverrides.current, isNull);
    });
  });

  group('ProxyHttpOverrides.createHttpClient', () {
    test('любой запрос уходит через указанный прокси', () {
      final overrides = ProxyHttpOverrides('127.0.0.1:8888');

      expect(
        overrides.findProxyFor(
          Uri.parse('https://api.alimentgo.example/catalog'),
        ),
        'PROXY 127.0.0.1:8888',
      );
    });

    test('клиент создаётся без ошибок', () {
      // Сами findProxy и badCertificateCallback write-only: проверяем,
      // что настройка клиента проходит, значение прокси — тестом выше.
      final client = ProxyHttpOverrides('localhost:8080')
          .createHttpClient(null);

      addTearDown(() => client.close(force: true));

      expect(client, isNotNull);
    });
  });

  group('NoopHttpInspector', () {
    test('в Dio ничего не добавляет и не открывается', () {
      const inspector = NoopHttpInspector();

      expect(inspector.dioInterceptor, isNull);
      expect(inspector.show, returnsNormally);
    });
  });
}
