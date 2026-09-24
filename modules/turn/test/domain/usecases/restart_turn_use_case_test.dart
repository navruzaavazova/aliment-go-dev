import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/domain/usecases/restart_turn_use_case.dart';

class _MockTurnRepository extends Mock implements TurnRepository {}

class _FixedUuid implements UuidGenerator {
  _FixedUuid();

  int calls = 0;

  @override
  String v4() => 'key-${++calls}';
}

/// Разворачивают `Result` — сам он отдаёт значение только через `fold`.
T? dataOf<T>(Result<AppFailure, T> result) =>
    result.fold(onSuccess: (value) => value, onFailure: (_) => null);

AppFailure? errorOf<T>(Result<AppFailure, T> result) =>
    result.fold(onSuccess: (_) => null, onFailure: (failure) => failure);

void main() {
  late _MockTurnRepository repository;
  late _FixedUuid uuid;
  late RestartTurnUseCase useCase;

  const caseId = 'case-1';
  const params = RestartTurnParams(
    caseId: caseId,
    input: MessageTurnInput('Пристав бездействует'),
  );

  setUpAll(() => registerFallbackValue(params.input));

  setUp(() {
    repository = _MockTurnRepository();
    uuid = _FixedUuid();
    useCase = RestartTurnUseCase(repository: repository, uuid: uuid);
  });

  When<Future<String>> whenCreate() => when(
    () => repository.createTurn(
      caseId: any(named: 'caseId'),
      input: any(named: 'input'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  test('новый ход с текстом прошлого и новым ключом', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');

    final result = await useCase(params);

    expect(dataOf(result), 'turn-2');
    verify(
      () => repository.createTurn(
        caseId: caseId,
        input: const MessageTurnInput('Пристав бездействует'),
        idempotencyKey: 'key-1',
      ),
    ).called(1);
  });

  test('каждое нажатие — свой ключ идемпотентности', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');

    await useCase(params);
    await useCase(params);

    verify(
      () => repository.createTurn(
        caseId: caseId,
        input: any(named: 'input'),
        idempotencyKey: 'key-2',
      ),
    ).called(1);
  });

  test('409 turn_in_progress — идём поллить тот ход', () async {
    whenCreate().thenThrow(const TurnInProgressFailure(turnId: 'turn-3'));

    final result = await useCase(params);

    expect(dataOf(result), 'turn-3');
  });

  test('нет сети — failure, экран остаётся на ошибке', () async {
    whenCreate().thenThrow(const NoConnectionFailure());

    final result = await useCase(params);

    expect(errorOf(result), const NoConnectionFailure());
  });

  test('ход с ответами — новый ход с теми же ответами', () async {
    whenCreate().thenAnswer((_) async => 'turn-2');
    const answers = AnswersTurnInput([
      QuestionAnswer(questionId: 'q5_1', value: StringAnswerValue('unknown')),
      QuestionAnswer(questionId: 'q7_2', value: NullAnswerValue()),
    ]);

    final result = await useCase(
      const RestartTurnParams(caseId: caseId, input: answers),
    );

    expect(dataOf(result), 'turn-2');
    verify(
      () => repository.createTurn(
        caseId: caseId,
        input: answers,
        idempotencyKey: 'key-1',
      ),
    ).called(1);
  });
}
