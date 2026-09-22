import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:situation/data/service/situation_local_reset.dart';
import 'package:situation/data/storage/situation_storage_key.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';

import '../support/memory_storage.dart';

class _MockSecureStorage extends Mock implements SecureStorage {}

void main() {
  late MemorySecureStorage secureStorage;
  late MemoryLocalStorage localStorage;
  late MockLogger logger;
  late SituationDraftRepositoryImpl repository;

  final draftsKey = SituationStorageKey.drafts.key;
  final installKey = SituationStorageKey.draftsInstall.key;

  setUpAll(() {
    registerFallbackValue(SituationStorageKey.drafts);
    registerFallbackValue(StackTrace.empty);
  });

  setUp(() {
    secureStorage = MemorySecureStorage();
    localStorage = MemoryLocalStorage();
    logger = MockLogger();
    repository = SituationDraftRepositoryImpl(
      secureStorage: secureStorage,
      localStorage: localStorage,
      uuid: SequentialUuid(),
      logger: logger,
    );
  });

  test('пусто — черновика нет', () async {
    expect(await repository.read('case-1'), isNull);
  });

  test('ввод переживает перезапуск, у каждого дела свой', () async {
    await repository.saveInput(
      'case-1',
      text: 'Пристав молчит',
      hints: const {SituationHint.bailiffInactive},
    );
    await repository.saveInput('case-2', text: 'Другое дело', hints: const {});

    expect(
      await repository.read('case-1'),
      const SituationDraft(
        text: 'Пристав молчит',
        hints: {SituationHint.bailiffInactive},
      ),
    );
    expect((await repository.read('case-2'))?.text, 'Другое дело');
  });

  test('ввод не забывает ключ и message отправки', () async {
    await repository.markSending(
      'case-1',
      const SituationDraft(
        text: 'Пристав молчит',
        idempotencyKey: 'key-1',
        sentMessage: 'Пристав молчит',
      ),
    );
    await repository.saveInput(
      'case-1',
      text: 'Пристав молчит год',
      hints: const {},
    );

    final draft = await repository.read('case-1');
    expect(draft?.text, 'Пристав молчит год');
    expect(draft?.idempotencyKey, 'key-1');
    expect(draft?.sentMessage, 'Пристав молчит');
  });

  test('remove стирает только своё дело; последнее — и хранилище', () async {
    await repository.saveInput('case-1', text: 'один', hints: const {});
    await repository.saveInput('case-2', text: 'два', hints: const {});

    await repository.remove('case-1');
    expect(await repository.read('case-1'), isNull);
    expect((await repository.read('case-2'))?.text, 'два');

    await repository.remove('case-2');
    expect(secureStorage.values, isEmpty);
    expect(localStorage.values, isEmpty);
  });

  test('пустой ввод без отправки не хранится', () async {
    await repository.saveInput('case-1', text: 'один', hints: const {});
    await repository.saveInput('case-1', text: '', hints: const {});

    expect(await repository.read('case-1'), isNull);
    expect(secureStorage.values, isEmpty);
  });

  test('битый JSON — черновиков нет, мусор стёрт', () async {
    secureStorage.values[draftsKey] = '{не json';

    expect(await repository.read('case-1'), isNull);
    expect(secureStorage.values, isEmpty);
  });

  test('черновики прошлой установки — стёрты', () async {
    await repository.saveInput('case-1', text: 'один', hints: const {});
    // Переустановка: keychain остался, SharedPreferences — нет.
    localStorage.values.remove(installKey);

    expect(await repository.read('case-1'), isNull);
    expect(secureStorage.values, isEmpty);
  });

  test('хранилище не открылось — черновика нет, запись в лог', () async {
    final failing = _MockSecureStorage();
    when(() => failing.getValue(any())).thenThrow(Exception('keychain'));
    final broken = SituationDraftRepositoryImpl(
      secureStorage: failing,
      localStorage: localStorage,
      uuid: SequentialUuid(),
      logger: logger,
    );

    expect(await broken.read('case-1'), isNull);
    verify(() => logger.error(any(), any(), message: any(named: 'message')))
        .called(1);
  });

  test('разовый сбой чтения не стирает черновики других дел', () async {
    await repository.saveInput('case-1', text: 'один', hints: const {});
    final flaky = _MockSecureStorage();
    when(() => flaky.getValue(any())).thenThrow(Exception('keychain'));
    final broken = SituationDraftRepositoryImpl(
      secureStorage: flaky,
      localStorage: localStorage,
      uuid: SequentialUuid(),
      logger: logger,
    );

    await broken.saveInput('case-2', text: 'два', hints: const {});

    verifyNever(() => flaky.setValue(any(), any()));
    verifyNever(() => flaky.deleteValue(any()));
    expect((await repository.read('case-1'))?.text, 'один');
  });

  test('неизвестная чипса пропускается, черновик цел', () async {
    await repository.saveInput(
      'case-1',
      text: 'один',
      hints: const {SituationHint.bailiffInactive},
    );
    final json =
        jsonDecode(secureStorage.values[draftsKey]!) as Map<String, dynamic>;
    ((json['drafts'] as Map<String, dynamic>)['case-1']
        as Map<String, dynamic>)['hints'] = <String>[
      'bailiffInactive',
      'removedHint',
    ];
    secureStorage.values[draftsKey] = jsonEncode(json);

    final draft = await repository.read('case-1');

    expect(draft?.text, 'один');
    expect(draft?.hints, {SituationHint.bailiffInactive});
  });

  test('forgetSending оставляет ввод и забывает ключ', () async {
    await repository.markSending(
      'case-1',
      const SituationDraft(
        text: 'один',
        hints: {SituationHint.hidesIncome},
        idempotencyKey: 'key-1',
        sentMessage: 'один',
      ),
    );

    await repository.forgetSending('case-1');

    expect(
      await repository.read('case-1'),
      const SituationDraft(text: 'один', hints: {SituationHint.hidesIncome}),
    );
  });

  test('битый JSON — в лог только тип ошибки, без текста', () async {
    secureStorage.values[draftsKey] = '{"drafts": "Иванов Пётр, ул. Ленина';

    await repository.read('case-1');

    final logged = verify(
      () => logger.error(captureAny(), any(), message: any(named: 'message')),
    ).captured;
    expect(logged.single, isA<Type>());
    expect(logged.join(), isNot(contains('Иванов')));
  });

  test('в лог не попадает текст ситуации', () async {
    secureStorage.values[draftsKey] = jsonEncode({
      'install': 'x',
      'drafts': {
        'case-1': {'text': 'Иванов Пётр, ул. Ленина, 1'},
      },
    });

    await repository.read('case-1');

    final logged = [...verify(() => logger.info(captureAny())).captured].join();
    expect(logged, isNot(contains('Иванов')));
  });

  test('сброс сессии стирает черновики всех дел', () async {
    await repository.saveInput('case-1', text: 'один', hints: const {});
    await repository.saveInput('case-2', text: 'два', hints: const {});

    await SituationLocalReset(
      secureStorage: secureStorage,
      localStorage: localStorage,
      uuid: SequentialUuid(),
      logger: logger,
    ).clear();

    expect(secureStorage.values, isEmpty);
    expect(await repository.read('case-2'), isNull);
  });

  group('rebind (D51)', () {
    test('черновик без дела переходит к делу', () async {
      await repository.saveInput('pending', text: 'гость', hints: const {});

      await repository.rebind(from: 'pending', to: 'case-1');

      expect(await repository.read('pending'), isNull);
      expect((await repository.read('case-1'))?.text, 'гость');
    });

    test('у дела свой черновик — он остаётся, старый стёрт', () async {
      await repository.saveInput('pending', text: 'старое', hints: const {});
      await repository.saveInput('case-1', text: 'свежее', hints: const {});

      await repository.rebind(from: 'pending', to: 'case-1');

      expect(await repository.read('pending'), isNull);
      expect((await repository.read('case-1'))?.text, 'свежее');
    });

    test('переносить нечего — черновики других дел целы', () async {
      await repository.saveInput('case-2', text: 'другое', hints: const {});

      await repository.rebind(from: 'pending', to: 'case-1');

      expect(await repository.read('case-1'), isNull);
      expect((await repository.read('case-2'))?.text, 'другое');
    });
  });
}
