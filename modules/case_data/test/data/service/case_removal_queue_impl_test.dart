import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRepository extends Mock implements CaseRepository {}

class _MockDrafts extends Mock implements LocalIntakeDraftService {}

class _MockLogger extends Mock implements Logger {}

class _SpyLocalData implements CaseLocalData {
  final List<String> forgotten = [];

  @override
  Future<void> forget(String caseId) async => forgotten.add(caseId);
}

void main() {
  late _MockRepository repository;
  late _MockDrafts drafts;
  late _SpyLocalData localData;
  late CaseRemovalQueueImpl queue;

  const first = CaseDeletion('case-1');
  const second = CaseDeletion('case-2');

  setUpAll(() => registerFallbackValue(StackTrace.empty));

  setUp(() {
    repository = _MockRepository();
    drafts = _MockDrafts();
    localData = _SpyLocalData();
    queue = CaseRemovalQueueImpl(
      repository: () => repository,
      drafts: drafts,
      localData: [localData],
      logger: _MockLogger(),
    );
    when(() => repository.deleteCase(caseId: any(named: 'caseId')))
        .thenAnswer((_) async {});
    when(drafts.discard).thenAnswer((_) async => null);
  });

  tearDown(() => queue.dispose());

  test('ожидающие удаления видны списку, запроса до flush нет', () {
    queue
      ..schedule(first)
      ..schedule(const DraftDeletion());

    expect(queue.pendingCaseIds, {'case-1'});
    expect(queue.isDraftPending, isTrue);
    verifyNever(() => repository.deleteCase(caseId: any(named: 'caseId')));
  });

  test('«Отменить» — удаления не было, flush ничего не шлёт', () async {
    queue.schedule(first);

    expect(queue.undo(first), isTrue);
    await queue.flush();

    expect(queue.pendingCaseIds, isEmpty);
    verifyNever(() => repository.deleteCase(caseId: any(named: 'caseId')));
  });

  test('flush — запрос, затем локальные данные дела', () async {
    queue.schedule(first);

    await queue.flush();

    verify(() => repository.deleteCase(caseId: 'case-1')).called(1);
    expect(localData.forgotten, ['case-1']);
    expect(queue.pendingCaseIds, isEmpty);
  });

  test('пока запрос в полёте — дело скрыто, отменить уже нельзя', () async {
    final pending = Completer<void>();
    when(() => repository.deleteCase(caseId: 'case-1'))
        .thenAnswer((_) => pending.future);
    queue.schedule(first);

    final flushing = queue.flush();

    expect(queue.pendingCaseIds, {'case-1'});
    expect(queue.undo(first), isFalse);
    pending.complete();
    await flushing;
  });

  test('сбой — дело возвращается, локальные данные целы, событие', () async {
    when(() => repository.deleteCase(caseId: 'case-1'))
        .thenThrow(const NoConnectionFailure());
    final failures = <CaseRemoval>[];
    queue.failures.listen(failures.add);
    queue
      ..schedule(first)
      ..schedule(second);

    await queue.flush();
    await pumpEventQueue();

    expect(failures, [first]);
    expect(queue.pendingCaseIds, isEmpty);
    expect(localData.forgotten, ['case-2']);
  });

  test('анкета без дела — только черновик, без запроса', () async {
    queue.schedule(const DraftDeletion());

    await queue.flush();

    verify(drafts.discard).called(1);
    verifyNever(() => repository.deleteCase(caseId: any(named: 'caseId')));
    expect(queue.isDraftPending, isFalse);
  });

  test('анкета успела создать дело — удаляется дело', () async {
    when(drafts.discard).thenAnswer((_) async => 'case-9');
    queue.schedule(const DraftDeletion());

    await queue.flush();

    verify(() => repository.deleteCase(caseId: 'case-9')).called(1);
    expect(localData.forgotten, ['case-9']);
  });

  test('два flush подряд — одно удаление уходит один раз', () async {
    queue.schedule(first);

    await Future.wait([queue.flush(), queue.flush()]);

    verify(() => repository.deleteCase(caseId: 'case-1')).called(1);
  });

  test('постановка в очередь — событие для S2', () async {
    final events = <CaseRemoval>[];
    queue.scheduled.listen(events.add);

    queue.schedule(first);
    await pumpEventQueue();

    expect(events, [first]);
  });

  test('закрылся тост одного — уходит только оно, второе ждёт', () async {
    queue
      ..schedule(first)
      ..schedule(second);

    await queue.flush(only: first);

    verify(() => repository.deleteCase(caseId: 'case-1')).called(1);
    verifyNever(() => repository.deleteCase(caseId: 'case-2'));
    expect(queue.undo(second), isTrue);
  });
}
