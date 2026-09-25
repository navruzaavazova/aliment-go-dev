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

  final cacheKey = ReferenceStorageKey.questionBank.key;
  final serverBank = QuestionBankResponse.fromJson(questionBankJson);

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    remote = _MockRemoteDataSource();
    storage = MemoryLocalStorage();
    logger = MockLogger();
  });

  QuestionBankRepositoryImpl repository() => QuestionBankRepositoryImpl(
    remoteDataSource: remote,
    localDataSource: QuestionBankLocalDataSourceImpl(
      localStorage: storage,
      logger: logger,
    ),
  );

  String cachedBank(String version) =>
      jsonEncode({...questionBankJson, 'version': version});

  test('кэша нет — с сервера, банк лёг в кэш', () async {
    when(remote.get).thenAnswer((_) async => serverBank);

    final bank = await repository().get();

    expect(bank.version, 'v1');
    expect(bank['q5_1']?.type, QuestionType.single);
    expect(bank['q7_2']?.options.map((o) => o.value), [
      'no_search',
      'no_arrest',
    ]);
    expect(bank['q99_1'], isNull);
    expect(
      jsonDecode(storage.values[cacheKey]! as String),
      containsPair('version', 'v1'),
    );
  });

  test('кэш есть — сервер не трогаем', () async {
    storage.values[cacheKey] = cachedBank('v0');

    final bank = await repository().get();

    expect(bank.version, 'v0');
    verifyNever(remote.get);
  });

  test('refresh — мимо кэша, кэш перезаписан', () async {
    storage.values[cacheKey] = cachedBank('v0');
    when(remote.get).thenAnswer((_) async => serverBank);

    final bank = await repository().get(refresh: true);

    expect(bank.version, 'v1');
    expect(
      jsonDecode(storage.values[cacheKey]! as String),
      containsPair('version', 'v1'),
    );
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

  test('сеть упала — ошибка наверх, кэш не тронут', () async {
    storage.values[cacheKey] = cachedBank('v0');
    when(remote.get).thenThrow(const NoConnectionFailure());

    await expectLater(
      repository().get(refresh: true),
      throwsA(isA<NoConnectionFailure>()),
    );
    expect(storage.values[cacheKey], cachedBank('v0'));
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
