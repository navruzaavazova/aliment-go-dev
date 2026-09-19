import 'package:common_base/utils.dart';
import 'package:debug_service/data/server_environment_resolver_impl.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDebugConfigStorage extends Mock implements DebugConfigStorage {}

void main() {
  const presets = ServerPresets(
    dev: 'https://dev.api.alimentgo.example',
    prod: 'https://api.alimentgo.example',
  );

  late _MockDebugConfigStorage storage;

  ServerEnvironmentResolverImpl resolver({
    required Flavor flavor,
    bool isDebugAvailable = true,
  }) => ServerEnvironmentResolverImpl(
    storage: storage,
    presets: presets,
    flavor: flavor,
    isDebugAvailable: isDebugAvailable,
  );

  void givenConfig(DebugConfig config) => when(storage.read).thenReturn(config);

  setUp(() {
    storage = _MockDebugConfigStorage();
    givenConfig(const DebugConfig());
  });

  group('ServerEnvironmentResolverImpl', () {
    test('дебаг недоступен — пресет флейвора, storage не читается', () {
      final baseUrl = resolver(
        flavor: Flavor.prod,
        isDebugAvailable: false,
      ).resolveBaseUrl();

      expect(baseUrl, presets.prod);
      verifyNever(storage.read);
    });

    test('prod-сборка игнорирует сохранённый custom URL', () {
      givenConfig(
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'https://ngrok.local',
        ),
      );

      expect(
        resolver(flavor: Flavor.prod, isDebugAvailable: false).resolveBaseUrl(),
        presets.prod,
      );
    });

    test('сервер не выбирали — пресет флейвора', () {
      expect(resolver(flavor: Flavor.dev).resolveBaseUrl(), presets.dev);
      expect(resolver(flavor: Flavor.prod).resolveBaseUrl(), presets.prod);
    });

    test('выбранное окружение важнее флейвора', () {
      givenConfig(const DebugConfig(serverKind: ServerKind.prod));
      expect(resolver(flavor: Flavor.dev).resolveBaseUrl(), presets.prod);

      givenConfig(const DebugConfig(serverKind: ServerKind.dev));
      expect(resolver(flavor: Flavor.prod).resolveBaseUrl(), presets.dev);
    });

    test('валидный custom URL', () {
      givenConfig(
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'http://10.0.2.2:8000',
        ),
      );

      expect(
        resolver(flavor: Flavor.dev).resolveBaseUrl(),
        'http://10.0.2.2:8000',
      );
    });

    test('битый custom URL — откат на пресет флейвора, а не пустая строка', () {
      givenConfig(
        const DebugConfig(serverKind: ServerKind.custom, customBaseUrl: 'api'),
      );

      expect(resolver(flavor: Flavor.dev).resolveBaseUrl(), presets.dev);
    });
  });
}
