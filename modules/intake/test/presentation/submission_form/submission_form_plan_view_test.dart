import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';
import '../../support/plan_form_fixture.dart';

/// Форма S4.5b, открытая с S9 «Отметить» (AG-0022).
void main() {
  late IntakeHarness harness;

  setUpAll(() async {
    await AppDateFormat.ensureInitialized();
    registerFallbackValue(
      AddSubmissionParams(
        caseId: '',
        submission: PlanFormFixture.caseEntity.facts.submissions.single,
      ),
    );
  });

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  void stubAdd(Future<Result<AppFailure, Case>> Function() answer) =>
      when(() => harness.mocks.addSubmission(any()))
          .thenAnswer((_) => answer());

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('лично: шапка шага, документ из плана, срок, без ответа', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    expect(find.text('Отметить подачу'), findsOneWidget);
    expect(find.text('Шаг 2 · Базовые ходатайства'), findsOneWidget);
    expect(find.text(CatalogFixture.calc.title), findsOneWidget);
    expect(find.text('Из плана · шаг 2'), findsOneWidget);
    expect(find.text('Изменить'), findsNothing);
    expect(find.text('Дата подачи'), findsOneWidget);
    expect(find.text('20.09.2026'), findsOneWidget);
    expect(
      find.text('Ответ ждём до 12 октября — 16 рабочих дней.'),
      findsOneWidget,
    );
    expect(find.text('Что получили в ответ'), findsNothing);
    expect(find.text('Ответа пока нет'), findsNothing);
    expect(find.text('Удалить подачу'), findsNothing);
    expect(
      find.textContaining('Госуслуги как канал не учитываем'),
      findsOneWidget,
    );
  });

  testWidgets('почтой без вручения — подача в пути уходит в дело (D63)', (
    tester,
  ) async {
    stubAdd(() async => Result.success(PlanFormFixture.caseEntity));
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await tapText(tester, 'Почтой');
    expect(find.text('Дата отправки'), findsOneWidget);
    expect(find.text('Дата вручения'), findsOneWidget);
    expect(find.textContaining('Ответ ждём до'), findsNothing);
    // Почтой идентификатор обязателен (D67): дата отправки, вручения, он.
    await tester.enterText(find.byType(EditableText).at(2), '80084512345678');
    await tester.pumpAndSettle();

    await tapText(tester, 'Сохранить подачу');

    final params =
        verify(() => harness.mocks.addSubmission(captureAny())).captured.single
            as AddSubmissionParams;
    expect(params.submission.deliveredAt, isNull);
    expect(harness.formRouter.results.single, isA<SubmissionAdded>());
  });

  testWidgets('срок в сутках — «Решение ждём до D — N суток.»', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      PlanFormFixture.args(
        deadline: const Deadline(
          kind: DeadlineKind.calendarDays,
          value: 10,
          from: DeadlineFrom.delivery,
        ),
      ),
    );

    expect(
      find.text('Решение ждём до 30 сентября — 10 суток.'),
      findsOneWidget,
    );
  });

  testWidgets('почтой с вручением — срок от вручения', (tester) async {
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await tapText(tester, 'Почтой');
    await tester.enterText(find.byType(EditableText).at(1), '25092026');
    await tester.pumpAndSettle();

    expect(
      find.text('Ответ ждём до 19 октября — 16 рабочих дней.'),
      findsOneWidget,
    );
  });

  testWidgets('сохранение: кнопка в загрузке, поля и «назад» выключены', (
    tester,
  ) async {
    final pending = Completer<Result<AppFailure, Case>>();
    stubAdd(() => pending.future);
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await tester.tap(find.text('Сохранить подачу'));
    await tester.pump();

    expect(tester.widget<AppButton>(find.byType(AppButton)).isLoading, isTrue);
    expect(tester.widget<DateField>(find.byType(DateField)).enabled, isFalse);

    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pump();
    expect(harness.formRouter.closeCalls, 0);

    pending.complete(Result.success(PlanFormFixture.caseEntity));
    await tester.pumpAndSettle();
    expect(harness.formRouter.results, [
      SubmissionAdded(
        PlanFormFixture.caseEntity,
        submission: PlanFormFixture.sent,
      ),
    ]);
  });

  testWidgets('сеть — тост с «Повторить», повтор шлёт снова', (tester) async {
    stubAdd(() async => const Result.failure(NoConnectionFailure()));
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await tapText(tester, 'Сохранить подачу');

    expect(
      find.text('Не удалось сохранить подачу. Проверьте интернет и повторите'),
      findsOneWidget,
    );
    expect(find.text('20.09.2026'), findsOneWidget);

    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    verify(() => harness.mocks.addSubmission(any())).called(2);
  });

  testWidgets('422 — текст сервера у поля', (tester) async {
    stubAdd(
      () async => Result.failure(
        FieldValidationFailure(
          message: 'invalid',
          fields: const ['submitted_at'],
          fieldMessages: const {'submitted_at': 'Дата позже сегодняшней'},
        ),
      ),
    );
    await harness.pumpSubmissionForm(tester, PlanFormFixture.args());

    await tapText(tester, 'Сохранить подачу');

    expect(find.text('Дата позже сегодняшней'), findsOneWidget);
    expect(harness.formRouter.results, isEmpty);
  });

  testWidgets('без шага и срока — «Документ плана», без подписи срока', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      PlanFormFixture.args(deadline: null, stepNumber: null, stepTitle: null),
    );

    expect(find.text('Отметить подачу'), findsOneWidget);
    expect(find.text('Документ плана'), findsOneWidget);
    expect(find.textContaining('Шаг'), findsNothing);
    expect(find.text('Из плана'), findsOneWidget);
    expect(find.textContaining('Ответ ждём до'), findsNothing);
  });

  testWidgets('360 × 640, крупный шрифт — без переполнения', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      PlanFormFixture.args(),
      textScale: 1.3,
      surfaceSize: const Size(360, 640),
    );

    await tapText(tester, 'Почтой');

    expect(tester.takeException(), isNull);
  });
}
