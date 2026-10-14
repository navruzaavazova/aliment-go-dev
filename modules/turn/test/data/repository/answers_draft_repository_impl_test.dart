import 'package:common_base/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/data/repository/answers_draft_repository_impl.dart';
import 'package:turn/data/service/turn_local_reset.dart';
import 'package:turn/data/storage/turn_storage_key.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';

import '../../support/memory_storage.dart';

class _FailingSecureStorage extends MemorySecureStorage {
  @override
  Future<void> setValue(StorageKey key, String value) async =>
      throw Exception('keychain locked');
}

class _CountingSecureStorage extends MemorySecureStorage {
  int deletes = 0;

  @override
  Future<void> deleteValue(StorageKey key) async {
    deletes++;
    await super.deleteValue(key);
  }
}

class _FailingLocalStorage extends MemoryLocalStorage {
  @override
  Future<void> setString(StorageKey key, String value) async =>
      throw Exception('disk full');
}

/// «Да» раскрытия (D66).
const _yes = {'yes'};

void main() {
  late MemoryLocalStorage storage;
  late MemorySecureStorage secure;
  late MockLogger logger;

  final draftKey = TurnStorageKey.answersDraft.key;

  const choices = {
    'q5_1': AnswerChoice.values({'employed'}),
    'q7_2': AnswerChoice.unknown(),
  };

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    storage = MemoryLocalStorage();
    secure = MemorySecureStorage();
    logger = MockLogger();
  });

  AnswersDraftRepositoryImpl repository() => AnswersDraftRepositoryImpl(
    localStorage: storage,
    secureStorage: secure,
    logger: logger,
  );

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

    await TurnLocalReset(
      localStorage: storage,
      secureStorage: secure,
      logger: logger,
    ).clear();

    expect(storage.values.keys, [bankKey]);
    expect(secure.values, isEmpty);
  });

  group('поля карточек — в SecureStorage (D66)', () {
    final fieldsKey = TurnStorageKey.answerFields.key;
    const withFields = {
      'q5_7': AnswerChoice.fields({
        'name': 'ООО «Ромашка»',
        'address': 'Москва',
      }),
      'q5_9': AnswerChoice.values(
        _yes,
        period: AnswerPeriodDraft(from: '2022', to: '2024'),
      ),
    };

    test('ПДн в LocalStorage нет, черновик читается целиком', () async {
      await repository().saveChoices('turn-1', withFields);

      expect(storage.values[draftKey], isNot(contains('Ромашка')));
      expect(storage.values[draftKey], contains('2022'));
      expect(secure.values[fieldsKey], contains('Ромашка'));
      expect(
        await repository().read('turn-1'),
        const AnswersDraft(turnId: 'turn-1', choices: withFields),
      );
    });

    test('отправка помнит поля: тот же выбор узнаётся', () async {
      await repository().markSending(
        const AnswersDraft(
          turnId: 'turn-1',
          choices: withFields,
          idempotencyKey: 'key-1',
          sentChoices: withFields,
        ),
      );

      expect((await repository().read('turn-1'))?.sentChoices, withFields);
    });

    test('полей не осталось — ключ SecureStorage стёрт', () async {
      await repository().saveChoices('turn-1', withFields);
      await repository().saveChoices('turn-1', choices);

      expect(secure.values, isEmpty);
    });

    test('поля другого хода не поднимаются и стираются', () async {
      secure.values[fieldsKey] =
          '{"turn_id":"turn-0","choices":{"q5_7":{"name":"Чужое"}}}';
      await repository().saveChoices('turn-1', const {
        'q5_7': AnswerChoice.unknown(),
      });
      secure.values[fieldsKey] =
          '{"turn_id":"turn-0","choices":{"q5_7":{"name":"Чужое"}}}';

      expect((await repository().read('turn-1'))?.choices, const {
        'q5_7': AnswerChoice.unknown(),
      });
      expect(secure.values, isEmpty);
    });

    test('черновика в LocalStorage нет — хвост полей стирается', () async {
      secure.values[fieldsKey] =
          '{"turn_id":"turn-1","choices":{"q5_7":{"name":"ООО"}}}';

      expect(await repository().read('turn-1'), isNull);
      expect(secure.values, isEmpty);
    });

    test('битые поля — черновик без полей, в лог только тип', () async {
      await repository().saveChoices('turn-1', withFields);
      secure.values[fieldsKey] = '{"turn_id": "turn-1", "choices": [';

      final draft = await repository().read('turn-1');

      expect(draft?.choices['q5_7']?.fieldValues, isEmpty);
      verify(
        () => logger.error(
          FormatException,
          any(),
          message: 'Поля черновика ответов не прочитаны',
        ),
      ).called(1);
    });

    test('remove — стёрты оба хранилища', () async {
      await repository().saveChoices('turn-1', withFields);

      await repository().remove('turn-1');

      expect(storage.values, isEmpty);
      expect(secure.values, isEmpty);
    });

    test('LocalStorage записался, SecureStorage — нет: выбор без полей, '
        'в лог только тип', () async {
      secure = _FailingSecureStorage();

      await repository().saveChoices('turn-1', withFields);

      final draft = await repository().read('turn-1');
      expect(draft?.choices['q5_7'], const AnswerChoice.fields({}));
      expect(draft?.choices['q5_9'], withFields['q5_9']);
      verify(
        () => logger.error(
          // Тип, а не сама ошибка: в ней могли быть значения полей.
          any(that: isA<Type>()),
          any(),
          message: 'Поля черновика ответов не записаны',
        ),
      ).called(1);
    });

    test(
      'первое нажатие без черновика — keychain не трогается лишний раз',
      () async {
        final counting = _CountingSecureStorage();
        secure = counting;

        await repository().saveChoices('turn-1', choices);

        // Только запись: полей нет — ключ стёрт один раз, без чтения хвоста.
        expect(counting.deletes, 1);
      },
    );
  });
}
