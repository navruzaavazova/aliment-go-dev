import 'package:common_base/utils.dart';
import 'package:debug_service/data/mock_data_policy_impl.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDebugConfigStorage extends Mock implements DebugConfigStorage {}

void main() {
  late _MockDebugConfigStorage storage;

  MockDataPolicyImpl policy({
    required Flavor flavor,
    bool isDebugAvailable = true,
  }) => MockDataPolicyImpl(
    storage: storage,
    flavor: flavor,
    isDebugAvailable: isDebugAvailable,
  );

  void givenMocks({required bool isEnabled}) =>
      when(storage.read).thenReturn(DebugConfig(useMocks: isEnabled));

  setUp(() {
    storage = _MockDebugConfigStorage();
    givenMocks(isEnabled: true);
  });

  group('MockDataPolicyImpl', () {
    test('в dev по умолчанию — моки', () {
      expect(policy(flavor: Flavor.dev).isEnabled, isTrue);
    });

    test('в dev моки выключаются переключателем дебаг-меню', () {
      givenMocks(isEnabled: false);

      expect(policy(flavor: Flavor.dev).isEnabled, isFalse);
    });

    test('в prod моков нет, что бы ни лежало в настройках', () {
      // Отладочная prod-сборка тоже видит дебаг-меню, но фикстуры
      // в prod не должны всплыть ни при каком сохранённом выборе.
      expect(policy(flavor: Flavor.prod).isEnabled, isFalse);
      verifyNever(storage.read);
    });

    test('без дебага сохранённый выбор не читается', () {
      givenMocks(isEnabled: false);

      expect(
        policy(flavor: Flavor.dev, isDebugAvailable: false).isEnabled,
        isTrue,
      );
      verifyNever(storage.read);
    });
  });
}
