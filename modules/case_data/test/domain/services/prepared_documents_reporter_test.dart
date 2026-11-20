import 'dart:async';

import 'package:case_data/domain/entities/prepared_documents_action.dart';
import 'package:case_data/domain/repository_interfaces/case_history_repository.dart';
import 'package:case_data/domain/services/prepared_documents_reporter.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CaseHistoryRepository {}

class _FixedClock implements AppClock {
  const _FixedClock(this.moment);

  final DateTime moment;

  @override
  DateTime now() => moment;
}

class _RecordingLogger implements Logger {
  final List<String> messages = [];

  @override
  void debug(String message) {}

  @override
  void info(String message) => messages.add(message);

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      messages.add(message);

  @override
  void error(Object error, StackTrace stackTrace, {String? message}) {}
}

void main() {
  setUpAll(() => registerFallbackValue(PreparedDocumentsAction.download));

  late _MockRepository repository;
  late _RecordingLogger logger;

  PreparedDocumentsReporter reporter(DateTime now) => PreparedDocumentsReporter(
    repository: repository,
    clock: _FixedClock(now),
    logger: logger,
  );

  void stubMark(Future<void> Function() answer) => when(
    () => repository.markDocumentsPrepared(
      caseId: any(named: 'caseId'),
      templateIds: any(named: 'templateIds'),
      action: any(named: 'action'),
      localDate: any(named: 'localDate'),
    ),
  ).thenAnswer((_) => answer());

  setUp(() {
    repository = _MockRepository();
    logger = _RecordingLogger();
  });

  test('local_date — местный день устройства, у самой полуночи', () async {
    stubMark(() async {});

    reporter(DateTime(2026, 11, 19, 23, 59, 59)).report(
      caseId: 'case-1',
      templateIds: const ['req_a', 'complaint_b'],
      action: PreparedDocumentsAction.download,
    );
    await pumpEventQueue();

    verify(
      () => repository.markDocumentsPrepared(
        caseId: 'case-1',
        templateIds: const ['req_a', 'complaint_b'],
        action: PreparedDocumentsAction.download,
        localDate: DateTime(2026, 11, 19),
      ),
    ).called(1);
  });

  test('не ждёт ответа: report возвращается до конца запроса', () async {
    final pending = Completer<void>();
    stubMark(() => pending.future);

    reporter(DateTime(2026, 11, 20, 0, 0, 1)).report(
      caseId: 'case-1',
      templateIds: const ['req_a'],
      action: PreparedDocumentsAction.share,
    );

    verify(
      () => repository.markDocumentsPrepared(
        caseId: 'case-1',
        templateIds: const ['req_a'],
        action: PreparedDocumentsAction.share,
        localDate: DateTime(2026, 11, 20),
      ),
    ).called(1);
    pending.complete();
    await pumpEventQueue();
  });

  test('ошибка не выходит наружу, в лог — template_id и тип сбоя', () async {
    stubMark(() async => throw const NoConnectionFailure());

    reporter(DateTime(2026, 11, 19, 12)).report(
      caseId: 'case-1',
      templateIds: const ['req_a'],
      action: PreparedDocumentsAction.download,
    );
    await pumpEventQueue();

    expect(logger.messages.single, contains('req_a'));
    expect(logger.messages.single, contains('NoConnectionFailure'));
  });

  test('сбой не типа AppFailure тоже не выходит наружу', () async {
    stubMark(() async => throw StateError('x'));

    expect(
      () => reporter(DateTime(2026, 11, 19, 12)).report(
        caseId: 'case-1',
        templateIds: const ['req_a'],
        action: PreparedDocumentsAction.share,
      ),
      returnsNormally,
    );
    await pumpEventQueue();

    expect(logger.messages.single, contains('req_a'));
    expect(logger.messages.single, contains('StateError'));
  });

  test('пустой список — вызова нет', () async {
    reporter(DateTime(2026, 11, 19, 12)).report(
      caseId: 'case-1',
      templateIds: const [],
      action: PreparedDocumentsAction.download,
    );
    await pumpEventQueue();

    verifyZeroInteractions(repository);
  });
}
