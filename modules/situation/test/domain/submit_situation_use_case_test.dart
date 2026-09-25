import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/data/repository/situation_draft_repository_impl.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/entities/submit_outcome.dart';
import 'package:situation/domain/failures/case_not_created_failure.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/submit_situation_use_case.dart';
import 'package:tokens/tokens.dart';

import '../support/memory_storage.dart';
import '../support/situation_mocks.dart';

class _MockTokensService extends Mock implements TokensService {}

class _MockTurnRepository extends Mock implements TurnRepository {}

void main() {
  late _MockTokensService tokens;
  late _MockTurnRepository turns;
  late SituationDraftRepositoryImpl drafts;
  late FakePendingCaseService pendingCase;
  late SubmitSituationUseCase submit;

  const caseId = 'case-1';
  const text = 'Пристав за год ничего не сделал, должник не платит алименты.';
  const input = SituationInput(
    caseId: caseId,
    text: text,
    hints: {SituationHint.bailiffInactive},
  );
  const message = '$text\n\n1. Пристав бездействует';

  When<Future<String>> whenCreate() => when(
    () => turns.createTurn(
      caseId: any(named: 'caseId'),
      input: any(named: 'input'),
      idempotencyKey: any(named: 'idempotencyKey'),
    ),
  );

  List<String> sentKeys() => verify(
    () => turns.createTurn(
      caseId: caseId,
      input: any(named: 'input'),
      idempotencyKey: captureAny(named: 'idempotencyKey'),
    ),
  ).captured.cast<String>();

  setUpAll(() => registerFallbackValue(const MessageTurnInput(message)));

  setUp(() {
    SituationDraftRepositoryImpl.resetQueue();
    tokens = _MockTokensService();
    turns = _MockTurnRepository();
    drafts = SituationDraftRepositoryImpl(
      secureStorage: MemorySecureStorage(),
      localStorage: MemoryLocalStorage(),
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
    pendingCase = FakePendingCaseService();
    submit = SubmitSituationUseCase(
      tokensService: tokens,
      turnRepository: turns,
      pendingCase: pendingCase,
      draftRepository: drafts,
      uuid: SequentialUuid(),
      logger: MockLogger(),
    );
    when(tokens.hasLiveSession).thenAnswer((_) async => true);
  });

  tearDown(() => pendingCase.dispose());

  test('нет сессии — стена без запроса, ввод в черновике', () async {
    when(tokens.hasLiveSession).thenAnswer((_) async => false);

    final result = await submit(input);

    expect(
      result,
      const Result<AppFailure, SubmitOutcome>.success(SubmitNeedsAccount()),
    );
    verifyZeroInteractions(turns);
    expect((await drafts.read(caseId))?.text, text);
  });

  test('202 — ход принят, message с чипсами, черновик стёрт', () async {
    whenCreate().thenAnswer((_) async => 'turn-1');

    final result = await submit(input);

    expect(
      result,
      const Result<AppFailure, SubmitOutcome>.success(
        SubmitAccepted(caseId: 'case-1', turnId: 'turn-1'),
      ),
    );
    verify(
      () => turns.createTurn(
        caseId: caseId,
        input: const MessageTurnInput(message),
        idempotencyKey: 'uuid-1',
      ),
    ).called(1);
    expect(await drafts.read(caseId), isNull);
  });

  test(
    '409 turn_in_progress — к идущему ходу, ввод на месте, ключ забыт',
    () async {
      whenCreate().thenThrow(const TurnInProgressFailure(turnId: 'turn-0'));

      final result = await submit(input);

      expect(
        result,
        const Result<AppFailure, SubmitOutcome>.success(
          SubmitTurnInProgress(caseId: 'case-1', turnId: 'turn-0'),
        ),
      );
      final draft = await drafts.read(caseId);
      expect(draft?.text, text);
      expect(draft?.hints, input.hints);
      expect(draft?.idempotencyKey, isNull);
      expect(draft?.sentMessage, isNull);
    },
  );

  test('после 409 тот же текст уходит новым ключом', () async {
    whenCreate().thenThrow(const TurnInProgressFailure(turnId: 'turn-0'));
    await submit(input);
    whenCreate().thenAnswer((_) async => 'turn-1');

    await submit(input);

    expect(sentKeys(), <String>['uuid-1', 'uuid-2']);
  });

  test('нет сети — ошибка, черновик с ключом и message на месте', () async {
    whenCreate().thenThrow(const NoConnectionFailure());

    final result = await submit(input);

    expect(
      result,
      const Result<AppFailure, SubmitOutcome>.failure(NoConnectionFailure()),
    );
    final draft = await drafts.read(caseId);
    expect(draft?.text, text);
    expect(draft?.idempotencyKey, 'uuid-1');
    expect(draft?.sentMessage, message);
  });

  test('повтор того же message — тот же ключ', () async {
    whenCreate().thenThrow(const NoConnectionFailure());
    await submit(input);
    whenCreate().thenAnswer((_) async => 'turn-1');

    await submit(input);

    expect(sentKeys(), <String>['uuid-1', 'uuid-1']);
  });

  test('другой message — новый ключ', () async {
    whenCreate().thenThrow(const NoConnectionFailure());
    await submit(input);

    await submit(const SituationInput(caseId: caseId, text: text, hints: {}));

    expect(sentKeys(), <String>['uuid-1', 'uuid-2']);
  });

  test(
    'ключ записан до запроса: убитое приложение повторит с ним же',
    () async {
      String? storedKey;
      whenCreate().thenAnswer((_) async {
        storedKey = (await drafts.read(caseId))?.idempotencyKey;

        return 'turn-1';
      });

      await submit(input);

      expect(storedKey, 'uuid-1');
    },
  );

  group('Дело из анкеты (D51)', () {
    const pendingInput = SituationInput(
      caseId: null,
      text: text,
      hints: {SituationHint.bailiffInactive},
    );
    const pendingKey = SituationDraftRepository.pendingKey;

    test(
      'гость — стена, ввод под служебным ключом, дело не создаётся',
      () async {
        when(tokens.hasLiveSession).thenAnswer((_) async => false);
        pendingCase.result = const PendingCaseCreated(
          CaseRef(id: caseId, title: 'Дело'),
        );

        final result = await submit(pendingInput);

        expect(
          result,
          const Result<AppFailure, SubmitOutcome>.success(SubmitNeedsAccount()),
        );
        expect((await drafts.read(pendingKey))?.text, text);
        verifyZeroInteractions(turns);
      },
    );

    test('вошёл — дело создано, ход по нему, черновик стёрт', () async {
      pendingCase.result = const PendingCaseCreated(
        CaseRef(id: caseId, title: 'Дело'),
      );
      await drafts.saveInput(pendingKey, text: text, hints: const {});
      whenCreate().thenAnswer((_) async => 'turn-1');

      final result = await submit(pendingInput);

      expect(
        result,
        const Result<AppFailure, SubmitOutcome>.success(
          SubmitAccepted(caseId: caseId, turnId: 'turn-1'),
        ),
      );
      expect(await drafts.read(pendingKey), isNull);
      expect(await drafts.read(caseId), isNull);
    });

    test('ход не ушёл — черновик уже у дела', () async {
      pendingCase.result = const PendingCaseCreated(
        CaseRef(id: caseId, title: 'Дело'),
      );
      await drafts.saveInput(pendingKey, text: text, hints: const {});
      whenCreate().thenThrow(const NoConnectionFailure());

      await submit(pendingInput);

      expect(await drafts.read(pendingKey), isNull);
      expect((await drafts.read(caseId))?.text, text);
    });

    test('нет сети — NoConnectionFailure, хода нет', () async {
      pendingCase.result = const PendingCaseFailed(
        PendingCaseFailure.noConnection,
      );

      final result = await submit(pendingInput);

      expect(
        result,
        const Result<AppFailure, SubmitOutcome>.failure(NoConnectionFailure()),
      );
      verifyZeroInteractions(turns);
    });

    for (final failed in <PendingCaseResult>[
      const PendingCaseFailed(PendingCaseFailure.server),
      const PendingCaseFailed(PendingCaseFailure.storage),
      const PendingCaseAbsent(),
    ]) {
      test('$failed — CaseNotCreatedFailure, хода нет', () async {
        pendingCase.result = failed;

        final result = await submit(pendingInput);

        expect(
          result.fold(onSuccess: (_) => null, onFailure: (f) => f),
          isA<CaseNotCreatedFailure>(),
        );
        verifyZeroInteractions(turns);
      });
    }
  });
}
