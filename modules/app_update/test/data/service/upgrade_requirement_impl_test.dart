import 'package:app_update/app_update.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:network/network.dart';

import '../../support/fakes.dart';

const _key = 'app_update_required_for';

void main() {
  late UpgradeRequiredSignal signal;
  late MemoryLocalStorage storage;
  late MockLogger logger;
  late UpgradeRequirementImpl requirement;

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    signal = UpgradeRequiredSignal();
    storage = MemoryLocalStorage();
    logger = MockLogger();
    requirement = UpgradeRequirementImpl(
      signal: signal,
      storage: storage,
      contractVersion: '0.2',
      logger: logger,
    )..attach();
  });

  tearDown(() => requirement.detach());

  group('до первого ответа — вердикт с прошлого запуска', () {
    test('426 на этой версии — блок с холодного старта', () {
      storage.values[_key] = '0.2';

      expect(requirement.isRequired, isTrue);
    });

    test('426 был на старой версии — приложение обновили, блока нет', () {
      storage.values[_key] = '0.1';

      expect(requirement.isRequired, isFalse);
    });

    test('ничего не помним — блока нет', () {
      expect(requirement.isRequired, isFalse);
    });
  });

  group('ответ сервера главнее памяти', () {
    test('426 — блок и запись версии', () async {
      signal.raise();
      await pumpEventQueue();

      expect(requirement.isRequired, isTrue);
      expect(storage.values[_key], '0.2');
    });

    test('версию приняли — блок снят и забыт', () async {
      storage.values[_key] = '0.2';

      signal.accept();
      await pumpEventQueue();

      expect(requirement.isRequired, isFalse);
      expect(storage.values.containsKey(_key), isFalse);
    });
  });

  test('запись не удалась — блок в этом процессе есть, сбой в логе', () async {
    storage.writeError = StateError('prefs');

    signal.raise();
    await pumpEventQueue();

    expect(requirement.isRequired, isTrue);
    verify(() => logger.error(any(), any(), message: any(named: 'message')))
        .called(1);
  });

  test('после detach вердикт больше не пишется', () async {
    await requirement.detach();

    signal.raise();
    await pumpEventQueue();

    expect(storage.values.containsKey(_key), isFalse);
  });
}
