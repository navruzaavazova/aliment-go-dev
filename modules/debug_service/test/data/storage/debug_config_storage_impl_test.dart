import 'package:common_base/storage.dart';
import 'package:debug_service/data/storage/debug_config_storage_impl.dart';
import 'package:debug_service/data/storage/debug_storage_key.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockLocalStorage extends Mock implements LocalStorage {}

void main() {
  late _MockLocalStorage localStorage;
  late DebugConfigStorageImpl storage;

  setUpAll(() => registerFallbackValue(DebugStorageKey.serverKind));

  setUp(() {
    localStorage = _MockLocalStorage();
    storage = DebugConfigStorageImpl(localStorage);

    when(() => localStorage.getString(any())).thenReturn(null);
    when(() => localStorage.getBool(any())).thenReturn(null);
    when(() => localStorage.setString(any(), any())).thenAnswer((_) async {});
    when(() => localStorage.setBool(any(), any())).thenAnswer((_) async {});
    when(() => localStorage.remove(any())).thenAnswer((_) async {});
  });

  group('DebugConfigStorageImpl.read', () {
    test('пустое хранилище — дефолтный конфиг', () {
      expect(storage.read(), const DebugConfig());
    });

    test('читает сохранённые поля', () {
      when(() => localStorage.getString(DebugStorageKey.serverKind))
          .thenReturn('custom');
      when(() => localStorage.getString(DebugStorageKey.customBaseUrl))
          .thenReturn('https://api.alimentgo.example');
      when(() => localStorage.getBool(DebugStorageKey.isProxyEnabled))
          .thenReturn(true);
      when(() => localStorage.getString(DebugStorageKey.proxyAddress))
          .thenReturn('localhost:9090');

      expect(
        storage.read(),
        const DebugConfig(
          serverKind: ServerKind.custom,
          customBaseUrl: 'https://api.alimentgo.example',
          isProxyEnabled: true,
          proxyAddress: 'localhost:9090',
        ),
      );
    });

    test('моки по умолчанию включены: dev-сборка живёт без бэкенда', () {
      expect(storage.read().useMocks, isTrue);
    });

    test('читает выключенные моки', () {
      when(() => localStorage.getBool(DebugStorageKey.useMocks))
          .thenReturn(false);

      expect(storage.read().useMocks, isFalse);
    });

    test('демо-дела по умолчанию видны — как на Render без заголовка', () {
      expect(storage.read().showDemoCases, isTrue);
    });

    test('читает скрытые демо-дела', () {
      when(() => localStorage.getBool(DebugStorageKey.showDemoCases))
          .thenReturn(false);

      expect(storage.read().showDemoCases, isFalse);
    });

    test('неизвестный serverKind — как «не выбрано», без падения', () {
      when(() => localStorage.getString(DebugStorageKey.serverKind))
          .thenReturn('staging');

      expect(storage.read().serverKind, isNull);
    });
  });

  group('DebugConfigStorageImpl.save', () {
    test('пишет все поля', () async {
      await storage.save(
        const DebugConfig(
          serverKind: ServerKind.dev,
          customBaseUrl: 'https://api.alimentgo.example',
          isProxyEnabled: true,
          proxyAddress: '10.0.2.2:8888',
          useMocks: false,
          showDemoCases: false,
        ),
      );

      verify(() => localStorage.setString(DebugStorageKey.serverKind, 'dev'))
          .called(1);
      verify(() => localStorage.setBool(DebugStorageKey.useMocks, false))
          .called(1);
      verify(() => localStorage.setBool(DebugStorageKey.showDemoCases, false))
          .called(1);
      verify(
        () => localStorage.setString(
          DebugStorageKey.customBaseUrl,
          'https://api.alimentgo.example',
        ),
      ).called(1);
      verify(() => localStorage.setBool(DebugStorageKey.isProxyEnabled, true))
          .called(1);
      verify(
        () => localStorage.setString(
          DebugStorageKey.proxyAddress,
          '10.0.2.2:8888',
        ),
      ).called(1);
    });

    test('serverKind == null — ключ удаляется', () async {
      await storage.save(const DebugConfig());

      verify(() => localStorage.remove(DebugStorageKey.serverKind)).called(1);
      verifyNever(
        () => localStorage.setString(DebugStorageKey.serverKind, any()),
      );
    });

    test('save → read возвращает то же самое', () async {
      const config = DebugConfig(
        serverKind: ServerKind.custom,
        customBaseUrl: 'https://staging.api.alimentgo.example',
        isProxyEnabled: true,
        proxyAddress: 'localhost:8080',
      );
      final stored = <String, Object>{};

      when(() => localStorage.setString(any(), any()))
          .thenAnswer((invocation) async {
            final key = invocation.positionalArguments.first as DebugStorageKey;
            stored[key.key] = invocation.positionalArguments[1] as String;
          });
      when(() => localStorage.setBool(any(), any()))
          .thenAnswer((invocation) async {
            final key = invocation.positionalArguments.first as DebugStorageKey;
            stored[key.key] = invocation.positionalArguments[1] as bool;
          });
      when(() => localStorage.getString(any())).thenAnswer((invocation) {
        final key = invocation.positionalArguments.first as DebugStorageKey;

        return stored[key.key] as String?;
      });
      when(() => localStorage.getBool(any())).thenAnswer((invocation) {
        final key = invocation.positionalArguments.first as DebugStorageKey;

        return stored[key.key] as bool?;
      });

      await storage.save(config);

      expect(storage.read(), config);
    });
  });
}
