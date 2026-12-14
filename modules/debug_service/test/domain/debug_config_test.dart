import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DebugConfig.isValidCustomUrl', () {
    test('http(s) с адресом — валиден', () {
      for (final url in [
        'https://api.alimentgo.example',
        'http://10.0.2.2:8000',
        'https://dev.api.alimentgo.example/v1',
      ]) {
        expect(
          DebugConfig(customBaseUrl: url).isValidCustomUrl,
          isTrue,
          reason: url,
        );
      }
    });

    test('без схемы, с пробелом или пустой — невалиден', () {
      for (final url in [
        '',
        'api.alimentgo.example',
        'ftp://api.alimentgo.example',
        'https://',
        'https:// api',
      ]) {
        expect(
          DebugConfig(customBaseUrl: url).isValidCustomUrl,
          isFalse,
          reason: url,
        );
      }
    });
  });

  group('DebugConfig.isValidProxyAddress', () {
    test('host:port — валиден', () {
      for (final address in [
        '127.0.0.1:8888',
        'localhost:8080',
        '192.168.1.5:9090',
      ]) {
        expect(
          DebugConfig(proxyAddress: address).isValidProxyAddress,
          isTrue,
          reason: address,
        );
      }
    });

    test('имя хоста тоже валидно — Charles на маке в общей сети', () {
      for (final address in ['macbook.local:8888', 'charles-mbp:8080']) {
        expect(
          DebugConfig(proxyAddress: address).isValidProxyAddress,
          isTrue,
          reason: address,
        );
      }
    });

    test('без порта или пустой — невалиден', () {
      for (final address in [
        '',
        '127.0.0.1',
        '127.0.0.1:',
        ':8888',
        'host:port',
      ]) {
        expect(
          DebugConfig(proxyAddress: address).isValidProxyAddress,
          isFalse,
          reason: address,
        );
      }
    });

    test('дефолт — адрес Charles', () {
      expect(const DebugConfig().proxyAddress, '127.0.0.1:8888');
      expect(const DebugConfig().isValidProxyAddress, isTrue);
    });
  });

  group('DebugConfig.isValid', () {
    test('пустой custom URL важен только для ServerKind.custom', () {
      expect(const DebugConfig(serverKind: ServerKind.dev).isValid, isTrue);
      expect(const DebugConfig(serverKind: ServerKind.custom).isValid, isFalse);
      expect(
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'https://api.alimentgo.example',
        ).isValid,
        isTrue,
      );
    });

    test('адрес прокси важен только при включённом прокси', () {
      expect(const DebugConfig(proxyAddress: 'мусор').isValid, isTrue);
      expect(
        const DebugConfig(isProxyEnabled: true, proxyAddress: 'мусор').isValid,
        isFalse,
      );
      expect(const DebugConfig(isProxyEnabled: true).isValid, isTrue);
    });
  });

  group('DebugConfig.copyWith', () {
    test('меняет только переданные поля', () {
      const config = DebugConfig(
        serverKind: ServerKind.custom,
        customBaseUrl: 'https://a.uz',
      );

      final updated = config.copyWith(isProxyEnabled: true);

      expect(updated.serverKind, ServerKind.custom);
      expect(updated.customBaseUrl, 'https://a.uz');
      expect(updated.isProxyEnabled, isTrue);
      expect(config.isProxyEnabled, isFalse);
    });

    test('равенство по значению — сравнение draft и saved в блоке', () {
      expect(const DebugConfig(), const DebugConfig());
      expect(
        const DebugConfig().copyWith(serverKind: ServerKind.dev),
        const DebugConfig(serverKind: ServerKind.dev),
      );
      expect(
        const DebugConfig(serverKind: ServerKind.dev),
        isNot(const DebugConfig(serverKind: ServerKind.prod)),
      );
    });

    test('демо-дела: по умолчанию видны, входят в равенство', () {
      expect(const DebugConfig().showDemoCases, isTrue);
      expect(
        const DebugConfig().copyWith(showDemoCases: false),
        const DebugConfig(showDemoCases: false),
      );
      // Иначе переключатель не активировал бы «Применить».
      expect(
        const DebugConfig(showDemoCases: false),
        isNot(const DebugConfig()),
      );
    });
  });

  group('DebugConfig.effectiveBaseUrl', () {
    const presets = ServerPresets(
      dev: 'https://dev.uz',
      prod: 'https://prod.uz',
    );

    test('сервер не выбран — пресет флейвора', () {
      expect(
        const DebugConfig().effectiveBaseUrl(presets, Flavor.prod),
        'https://prod.uz',
      );
    });

    test('выбранное окружение важнее флейвора', () {
      expect(
        const DebugConfig(serverKind: ServerKind.prod)
            .effectiveBaseUrl(presets, Flavor.dev),
        'https://prod.uz',
      );
    });

    test('валидный custom URL', () {
      expect(
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'http://10.0.2.2:8000',
        ).effectiveBaseUrl(presets, Flavor.dev),
        'http://10.0.2.2:8000',
      );
    });

    test('битый custom URL — откат на пресет флейвора', () {
      expect(
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'api',
        ).effectiveBaseUrl(presets, Flavor.dev),
        'https://dev.uz',
      );
    });
  });

  group('ServerPresets', () {
    const presets = ServerPresets(
      dev: 'https://dev.uz',
      prod: 'https://prod.uz',
    );

    test('baseUrlFor отдаёт адрес флейвора', () {
      expect(presets.baseUrlFor(Flavor.dev), 'https://dev.uz');
      expect(presets.baseUrlFor(Flavor.prod), 'https://prod.uz');
    });
  });
}
