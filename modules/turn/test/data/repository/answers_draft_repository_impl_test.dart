import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/data/service/turn_local_reset.dart';
import 'package:turn/data/storage/turn_storage_key.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';

import '../../support/memory_storage.dart';

class _FailingLocalStorage extends MemoryLocalStorage {
  @override
  Future<void> setString(StorageKey key, String value) async =>
      throw Exception('disk full');
}

void main() {
  late MemoryLocalStorage storage;
  late MockLogger logger;

  final draftKey = TurnStorageKey.answersDraft.key;

  const choices = {
    'q5_1': AnswerChoice.values({'employed'}),
    'q7_2': AnswerChoice.unknown(),
  };

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    storage = MemoryLocalStorage();
    logger = MockLogger();
  });

  AnswersDraftRepositoryImpl repository() =>
      AnswersDraftRepositoryImpl(localStorage: storage, logger: logger);

  test('пусто — черновика нет', () async {
    expect(await repository().read('turn-1'), isNull);
  });

  test('выбор переживает перезапуск: новый экземпляр читает его же', () async {
    await repository().saveChoices('turn-1', choices);

    expect(
      await repository().read('turn-1'),
      const AnswersDraft(turnId: 'turn-1', choices: choices),
    );
  });

  test('черновик другого хода не отдаётся', () async {
    await repository().saveChoices('turn-1', choices);

    expect(await repository().read('turn-2'), isNull);
  });

  test('выбор по другому ходу затирает прошлый черновик', () async {
    final drafts = repository();
    await drafts.markSending(
      const AnswersDraft(
        turnId: 'turn-1',
        choices: choices,
        idempotencyKey: 'key-1',
        sentChoices: choices,
      ),
    );

    await drafts.saveChoices('turn-2', const {'q9_1': AnswerChoice.unknown()});

    expect(await drafts.read('turn-1'), isNull);
    expect(
      await drafts.read('turn-2'),
      const AnswersDraft(
        turnId: 'turn-2',
        choices: {'q9_1': AnswerChoice.unknown()},
      ),
    );
  });

  test('новый выбор не забывает отправку', () async {
    final drafts = repository();
    await drafts.markSending(
      const AnswersDraft(
        turnId: 'turn-1',
        choices: choices,
        idempotencyKey: 'key-1',
        sentChoices: choices,
      ),
    );

    await drafts.saveChoices('turn-1', const {
      'q5_1': AnswerChoice.values({'unemployed'}),
    });

    final draft = await drafts.read('turn-1');
    expect(draft?.idempotencyKey, 'key-1');
    expect(draft?.sentChoices, choices);
    expect(draft?.choices, const {
      'q5_1': AnswerChoice.values({'unemployed'}),
    });
  });

  test('forgetSending — ключ забыт, выбор на месте', () async {
    final drafts = repository();
    await drafts.markSending(
      const AnswersDraft(
        turnId: 'turn-1',
        choices: choices,
        idempotencyKey: 'key-1',
        sentChoices: choices,
      ),
    );

    await drafts.forgetSending('turn-1');

    expect(
      await drafts.read('turn-1'),
      const AnswersDraft(turnId: 'turn-1', choices: choices),
    );
  });

  test('remove чужого хода черновик не трогает', () async {
    final drafts = repository();
    await drafts.saveChoices('turn-1', choices);

    await drafts.remove('turn-2');
    expect(await drafts.read('turn-1'), isNotNull);

    await drafts.remove('turn-1');
    expect(storage.values, isNot(contains(draftKey)));
  });

  test('битый черновик — стёрт, «черновика нет», в лог', () async {
    storage.values[draftKey] = '{"turn_id": ';

    expect(await repository().read('turn-1'), isNull);
    expect(storage.values, isNot(contains(draftKey)));
    verify(
      () => logger.error(
        any(),
        any(),
        message: 'Черновик ответов не разобран — стираем',
      ),
    ).called(1);
  });

  test('не записался — в лог, наверх не летит', () async {
    storage = _FailingLocalStorage();

    await repository().saveChoices('turn-1', choices);

    verify(
      () => logger.error(any(), any(), message: 'Черновик ответов не записан'),
    ).called(1);
  });

  test('TurnLocalReset — черновик стёрт, кэш банка остался', () async {
    await repository().saveChoices('turn-1', choices);
    // Ключ кэша банка — `ReferenceStorageKey.questionBank` модуля `reference`.
    const bankKey = 'turn_question_bank';
    storage.values[bankKey] = '{}';

    await TurnLocalReset(localStorage: storage, logger: logger).clear();

    expect(storage.values.keys, [bankKey]);
  });
}
