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
}
