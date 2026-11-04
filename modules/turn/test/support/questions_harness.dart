import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:reference/reference.dart';
import 'package:turn/di/questions_di_module.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/question_round_outcome.dart';
import 'package:turn/domain/entities/questions_target.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/load_question_round_use_case.dart';
import 'package:turn/domain/usecases/save_answers_draft_use_case.dart';
import 'package:turn/domain/usecases/submit_answers_use_case.dart';
import 'package:turn/presentation/questions/bloc/questions_bloc.dart';
import 'package:turn/presentation/questions/questions_screen.dart';
import 'package:turn/router/questions_router.dart';
import 'package:ui_kit/ui_kit.dart';

import 'memory_storage.dart';
import 'questions_fixture.dart';
import 'turn_harness.dart';

class MockLoadQuestionRoundUseCase extends Mock
    implements LoadQuestionRoundUseCase {}

class MockSaveAnswersDraftUseCase extends Mock
    implements SaveAnswersDraftUseCase {}

class MockSubmitAnswersUseCase extends Mock implements SubmitAnswersUseCase {}

/// Роутер-регистратор: запоминает выходы, никуда не ведёт.
class FakeQuestionsRouter implements QuestionsRouter {
  final List<String> turns = <String>[];
  int caseCalls = 0;
  int backCalls = 0;

  @override
  void openTurn(BuildContext context, {required String turnId}) =>
      turns.add(turnId);

  @override
  void openCase(BuildContext context) => caseCalls++;

  @override
  void back(BuildContext context) => backCalls++;
}

/// Use case'ы S7 — один набор на тест.
class QuestionsMocks {
  final MockLoadQuestionRoundUseCase loadRound = MockLoadQuestionRoundUseCase();
  final MockSaveAnswersDraftUseCase saveDraft = MockSaveAnswersDraftUseCase();
  final MockSubmitAnswersUseCase submit = MockSubmitAnswersUseCase();
}

/// DI вопросов для тестов: use case'ы — моки, блок настоящий.
class QuestionsTestDiModule extends QuestionsDiModule {
  const QuestionsTestDiModule(this.mocks);

  final QuestionsMocks mocks;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactoryParam<QuestionsBloc, QuestionsTarget, void>(
        (target, _) => QuestionsBloc(
          target: target,
          loadRound: mocks.loadRound,
          saveDraft: mocks.saveDraft,
          submitAnswers: mocks.submit,
          clock: FixedClock(DateTime(2026, 10, 14)),
        ),
      );
}

/// Всё, что нужно виджет-тесту S7. Один экземпляр на тест:
/// `setUp(() async => harness = await QuestionsHarness.setUp())`.
class QuestionsHarness {
  QuestionsHarness._() {
    whenRound();
    when(() => mocks.saveDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  }

  static Future<QuestionsHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(target);
    registerFallbackValue(
      const AnswersDraftInput(turnId: 'turn-1', choices: {}),
    );
    registerFallbackValue(
      const SubmitAnswersParams(target: target, questions: [], choices: {}),
    );

    return QuestionsHarness._();
  }

  static const target = RoundQuestionsTarget(
    TurnTarget(caseId: 'case-1', turnId: 'turn-1'),
  );

  final QuestionsMocks mocks = QuestionsMocks();
  final FakeQuestionsRouter router = FakeQuestionsRouter();
  late final QuestionsTestDiModule module = QuestionsTestDiModule(mocks);

  /// Раунд 2 из фикстуры с выбором [choices].
  ///
  /// Ответ создаётся на вызове, а не заранее: `Future` из `setUp` живёт вне
  /// fake-async зоны теста, и `pumpAndSettle` его не дожидается.
  void whenRound({
    Map<String, AnswerChoice> choices = const {},
    List<Question>? questions,
  }) => when(() => mocks.loadRound(any())).thenAnswer(
    (_) async => Result.success(
      QuestionRound(
        round: 2,
        questions: questions ?? fixtureRound,
        choices: choices,
      ),
    ),
  );

  /// Загрузка отвечает [outcome] — вопросы блока и прочее (D74).
  void whenOutcome(QuestionRoundOutcome outcome) =>
      when(() => mocks.loadRound(any()))
          .thenAnswer((_) async => Result.success(outcome));

  /// Загрузка отвечает [result] — `Future` из тела теста.
  void whenLoad(Future<Result<AppFailure, QuestionRoundOutcome>> result) =>
      when(() => mocks.loadRound(any())).thenAnswer((_) => result);

  /// S7 в корпусе макета: безопасная зона 58 · 34.
  Future<void> pump(
    WidgetTester tester, {
    QuestionsTarget target = QuestionsHarness.target,
    double textScale = 1,
    Size surfaceSize = turnSurfaceSize,
    bool settle = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = surfaceSize;
    addTearDown(tester.view.reset);
    const padding = EdgeInsets.only(top: 58, bottom: 34);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: padding,
            viewPadding: padding,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: QuestionsScreen(target: target, router: router, module: module),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }
}
