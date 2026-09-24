import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/entities/cancel_outcome.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/cancel_turn_use_case.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

/// Разворачивают `Result` — сам он отдаёт значение только через `fold`.
T? dataOf<T>(Result<AppFailure, T> result) =>
    result.fold(onSuccess: (value) => value, onFailure: (_) => null);

AppFailure? errorOf<T>(Result<AppFailure, T> result) =>
    result.fold(onSuccess: (_) => null, onFailure: (failure) => failure);

void main() {
  late _MockTurnRepository repository;
  late CancelTurnUseCase useCase;

  const target = TurnTarget(caseId: 'case-1', turnId: 'turn-1');

  final cancelled = Turn(
    id: target.turnId,
    caseId: target.caseId,
    status: TurnStatus.cancelled,
    input: const MessageTurnInput('Пристав бездействует'),
    createdAt: DateTime.utc(2026, 9, 19, 10),
  );

  setUp(() {
    repository = _MockTurnRepository();
    useCase = CancelTurnUseCase(repository: repository);
  });

  When<Future<Turn>> whenCancel() => when(
    () => repository.cancelTurn(
      caseId: any(named: 'caseId'),
      turnId: any(named: 'turnId'),
    ),
  );

  test('200 — ход отменён', () async {
    whenCancel().thenAnswer((_) async => cancelled);

    final result = await useCase(target);

    expect(dataOf(result), TurnCancelled(cancelled));
    verify(
      () => repository.cancelTurn(caseId: target.caseId, turnId: target.turnId),
    ).called(1);
  });

  test('ход успел закончиться — не ошибка, а «веди на результат»', () async {
    whenCancel().thenThrow(
      const TurnNotCancellableFailure(status: TurnStatus.ready),
    );

    final result = await useCase(target);

    expect(dataOf(result), const TurnAlreadyFinished(TurnStatus.ready));
  });

  test('статуса в 409 не было — unknown, экран перечитает ход', () async {
    whenCancel().thenThrow(
      const TurnNotCancellableFailure(status: TurnStatus.unknown),
    );

    final result = await useCase(target);

    expect(dataOf(result), const TurnAlreadyFinished(TurnStatus.unknown));
  });

  test('нет сети — failure, остаёмся на S6', () async {
    whenCancel().thenThrow(const NoConnectionFailure());

    final result = await useCase(target);

    expect(errorOf(result), const NoConnectionFailure());
  });

  test('404 — хода нет', () async {
    whenCancel().thenThrow(const TurnNotFoundFailure());

    final result = await useCase(target);

    expect(errorOf(result), isA<TurnNotFoundFailure>());
  });
}
