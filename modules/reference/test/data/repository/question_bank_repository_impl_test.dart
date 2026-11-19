import 'dart:convert';

import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/data/data_source/question_bank_local_data_source.dart';
import 'package:reference/data/data_source/question_bank_remote_data_source.dart';
import 'package:reference/data/dto/question_bank_response.dart';
import 'package:reference/data/repository/question_bank_repository_impl.dart';
import 'package:reference/data/storage/reference_storage_key.dart';
import 'package:reference/domain/entities/question.dart';

import '../../support/memory_storage.dart';
import '../../support/question_bank_fixture.dart';

class _MockRemoteDataSource extends Mock
    implements QuestionBankRemoteDataSource {}

class _FailingLocalStorage extends MemoryLocalStorage {
  @override
  Future<void> setString(StorageKey key, String value) async =>
      throw Exception('disk full');
}

void main() {
  late _MockRemoteDataSource remote;
  late MemoryLocalStorage storage;
  late MockLogger logger;
  late FixedClock clock;

  final now = DateTime.utc(2026, 9, 25, 12);
  final cacheKey = ReferenceStorageKey.questionBank.key;
  final serverBank = QuestionBankResponse.fromJson(questionBankJson);

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    remote = _MockRemoteDataSource();
    storage = MemoryLocalStorage();
    logger = MockLogger();
    clock = FixedClock(now);
  });

  QuestionBankRepositoryImpl repository() => QuestionBankRepositoryImpl(
    remoteDataSource: remote,
    localDataSource: QuestionBankLocalDataSourceImpl(
      localStorage: storage,
      logger: logger,
    ),
    clock: clock,
  );

  /// Кэш версии [version], полученный [age] назад; без [blocks] — кэш
  /// клиента до AG-0037.
  String cachedBank(
    String version, {
    Duration age = Duration.zero,
    bool blocks = true,
  }) {
    final bank = {
      ...questionBankJson,
      'version': version,
      if (blocks) 'blocks': <Object>[],
    };

    return cacheEnvelope(bank, fetchedAt: now.subtract(age));
  }

  Map<String, dynamic> stored() =>
      jsonDecode(storage.values[cacheKey]! as String) as Map<String, dynamic>;

  test('кэша нет — с сервера, банк лёг в кэш со временем получения', () async {
    when(remote.get).thenAnswer((_) async => serverBank);

    final bank = await repository().get();

    expect(bank.version, 'v1');
    expect(bank['q5_1']?.type, QuestionType.single);
    expect(bank['q7_2']?.options.map((o) => o.value), [
      'no_search',
      'no_arrest',
    ]);
    expect(bank['q99_1'], isNull);
    expect(stored()['fetched_at'], now.toIso8601String());
    expect(stored()['value'], containsPair('version', 'v1'));
  });

  test('группа 2 (D66): поля, раскрытие и exclusive переживают кэш', () async {
    when(remote.get).thenAnswer(
      (_) async => QuestionBankResponse.fromJson(questionBankGroup2Json),
    );
    await repository().get();
    clearInteractions(remote);

    final bank = await repository().get();

    verifyNever(remote.get);
    expect(bank['q5_7']?.fields.map((f) => f.key), ['name', 'address']);
    expect(bank['q5_7']?.isAnswerable, isTrue);
    expect(
      bank['q5_9']?.supportedFollowUp,
      const QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.yearPeriod,
      ),
    );
    expect(bank['q5_13']?.options.last.exclusive, isTrue);
  });

  test('кэш до D66 без новых ключей — значения по умолчанию', () async {
    storage.values[cacheKey] = cachedBank('v0');

    final bank = await repository().get();

    expect(bank['q5_1']?.fields, isEmpty);
    expect(bank['q5_1']?.followUp, isNull);
    expect(bank['q5_1']?.options.every((o) => !o.exclusive), isTrue);
    expect(bank['q5_1']?.isAnswerable, isTrue);
    expect(bank['q9_1']?.isAnswerable, isFalse);
  });

  test('свежий кэш до AG-0037 без blocks — с сервера (D74)', () async {
    storage.values[cacheKey] = cachedBank('v1', blocks: false);
    when(remote.get).thenAnswer(
      (_) async => QuestionBankResponse.fromJson(questionBankBlocksJson),
    );

    final bank = await repository().get();

    verify(remote.get).called(1);
    expect(bank.blocks.map((block) => block.id), ['search', 'penalty']);
  });

  test('сервер без blocks — в кэш пустым списком, кэш свежий', () async {
    when(remote.get).thenAnswer((_) async => serverBank);
    await repository().get();
    clearInteractions(remote);

    final bank = await repository().get();

    verifyNever(remote.get);
    expect(bank.blocks, isEmpty);
    expect(stored()['value'], containsPair('blocks', <Object>[]));
  });

  test('блоки, show_if, раскрытия D74 и on_reply переживают кэш', () async {
    when(remote.get).thenAnswer(
      (_) async => QuestionBankResponse.fromJson(questionBankBlocksJson),
    );
    final fresh = await repository().get();
    clearInteractions(remote);

    final bank = await repository().get();

    verifyNever(remote.get);
    expect(bank, fresh);
    expect(bank.block('search')?.closedReasonText('not_hiding'), 'Не нужен.');
    expect(bank['q4_2']?.showIf?.values, {'no'});
    expect(bank['q14_3']?.onReply, isTrue);
    expect(bank['q14_2']?.onReply, isFalse);
    expect(
      bank['q14_2']?.followUp,
      const QuestionFollowUp(
        onValue: 'yes',
        kind: QuestionFollowUpKind.monthPeriod,
        label: 'Период',
      ),
    );
  });

  test('свежий кэш — сервер не трогаем', () async {
    storage.values[cacheKey] = cachedBank('v0', age: const Duration(hours: 23));

    final bank = await repository().get();

    expect(bank.version, 'v0');
    verifyNever(remote.get);
  });

  test('кэш старше суток — с сервера, кэш перезаписан', () async {
    storage.values[cacheKey] = cachedBank('v0', age: const Duration(hours: 25));
    when(remote.get).thenAnswer((_) async => serverBank);

    expect((await repository().get()).version, 'v1');
    expect(stored()['value'], containsPair('version', 'v1'));
  });

  test('кэш протух, сервер не ответил — старый кэш вместо ошибки', () async {
    storage.values[cacheKey] = cachedBank('v0', age: const Duration(days: 3));
    when(remote.get).thenThrow(const NoConnectionFailure());

    expect((await repository().get()).version, 'v0');
  });

  test('кэш AG-0014 без конверта — читается, но протухшим', () async {
    storage.values[cacheKey] = jsonEncode({
      ...questionBankJson,
      'version': 'v0',
    });
    when(remote.get).thenThrow(const NoConnectionFailure());

    expect((await repository().get()).version, 'v0');
    verify(remote.get).called(1);
  });

  test('refresh — мимо кэша, кэш перезаписан', () async {
    storage.values[cacheKey] = cachedBank('v0');
    when(remote.get).thenAnswer((_) async => serverBank);

    final bank = await repository().get(refresh: true);

    expect(bank.version, 'v1');
    expect(stored()['value'], containsPair('version', 'v1'));
  });

  test('refresh и сеть упала — ошибка наверх, кэш не тронут', () async {
    storage.values[cacheKey] = cachedBank('v0');
    when(remote.get).thenThrow(const NoConnectionFailure());

    await expectLater(
      repository().get(refresh: true),
      throwsA(isA<NoConnectionFailure>()),
    );
    expect(storage.values[cacheKey], cachedBank('v0'));
  });

  test('кэша нет и сеть упала — ошибка наверх', () async {
    when(remote.get).thenThrow(const NoConnectionFailure());

    await expectLater(repository().get(), throwsA(isA<NoConnectionFailure>()));
  });

  test('битый кэш — стёрт, банк с сервера, в лог', () async {
    storage.values[cacheKey] = '{"version": 1';
    when(remote.get).thenAnswer((_) async => serverBank);

    final bank = await repository().get();

    expect(bank.version, 'v1');
    verify(
      () => logger.error(
        any(),
        any(),
        message: 'Кэш банка вопросов не разобран — стираем',
      ),
    ).called(1);
  });

  test('кэш из прошлой формы — стёрт, банк с сервера', () async {
    storage.values[cacheKey] = jsonEncode({'version': 'v0'});
    when(remote.get).thenAnswer((_) async => serverBank);

    expect((await repository().get()).version, 'v1');
  });

  test('кэш не записался — банк всё равно отдан, в лог', () async {
    storage = _FailingLocalStorage();
    when(remote.get).thenAnswer((_) async => serverBank);

    expect((await repository().get()).version, 'v1');
    verify(
      () =>
          logger.error(any(), any(), message: 'Кэш банка вопросов не записан'),
    ).called(1);
  });
}
