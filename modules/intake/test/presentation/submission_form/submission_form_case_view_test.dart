import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/usecases/delete_submission_use_case.dart';
import 'package:intake/domain/usecases/update_submission_use_case.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/case_form_fixture.dart';
import '../../support/catalog_fixture.dart';
import '../../support/intake_harness.dart';

/// Форма S4.5b из «Мои подачи» (AG-0023): правка и удаление подачи дела.
void main() {
  late IntakeHarness harness;

  setUpAll(() async {
    await AppDateFormat.ensureInitialized();
    registerFallbackValue(
      const DeleteSubmissionParams(caseId: '', submissionId: ''),
    );
    registerFallbackValue(
      UpdateSubmissionParams(
        caseId: '',
        submissionId: '',
        submission: CaseFormFixture.submission,
      ),
    );
  });

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('422 по реквизитам ответа — текст сервера под полем (ревью)', (
    tester,
  ) async {
    when(() => harness.mocks.updateSubmission(any())).thenAnswer(
      (_) async => Result.failure(
        FieldValidationFailure(
          fields: const ['response_doc_kind'],
          fieldMessages: const {
            'response_essence': 'Суть не подходит к документу',
            'response_essence_text': 'Слишком длинно',
          },
        ),
      ),
    );
    await harness.pumpSubmissionForm(
      tester,
      CaseFormFixture.edit(
        submission: Submission(
          id: CaseFormFixture.submissionId,
          templateId: CatalogFixture.calc.id,
          submittedAt: DateTime(2026, 9),
          deliveredAt: DateTime(2026, 9, 3),
          channel: SubmissionChannel.post,
          trackingNumber: '80084512345678',
          response: SubmissionResponse.refusal,
          responseAt: DateTime(2026, 9, 10),
          responseDocKind: ResponseDocKind.ruling,
          responseEssence: ResponseEssence.other,
          responseEssenceText: 'Выход запланирован',
        ),
        track: CaseFormFixture.appealTrack,
      ),
    );

    await tapText(tester, 'Сохранить подачу');

    expect(find.text('Суть не подходит к документу'), findsOneWidget);
    expect(find.text('Слишком длинно'), findsOneWidget);
    // Без текста сервера — общий «Проверьте это поле» под чипами вида.
    expect(find.text('Проверьте это поле'), findsOneWidget);
    expect(find.text('Не удалось сохранить подачу'), findsNothing);
    expect(harness.formRouter.results, isEmpty);
  });

  testWidgets('правка: шапка «Мои подачи», срок из трека, «Удалить подачу»', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(tester, CaseFormFixture.edit());

    expect(find.text('Подача'), findsOneWidget);
    expect(find.text('Мои подачи'), findsOneWidget);
    expect(find.text('01.09.2026'), findsOneWidget);
    expect(find.text('03.09.2026'), findsOneWidget);
    expect(
      find.text('Ответ ждём до 25 сентября — 16 рабочих дней.'),
      findsOneWidget,
    );
    expect(find.text('ЧТО ПОЛУЧИЛИ В ОТВЕТ'), findsOneWidget);
    expect(find.text('Удалить подачу'), findsOneWidget);
  });

  testWidgets('отказ — «Жалобу — до D» под датой ответа', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      CaseFormFixture.edit(
        submission: CaseFormFixture.refused,
        track: CaseFormFixture.appealTrack,
      ),
    );

    final caption = find.text(
      'Жалобу — до 24 сентября, 10 рабочих дней с вручения копии.',
    );
    await tester.ensureVisible(caption);
    expect(caption, findsOneWidget);
    expect(
      tester.getTopLeft(caption).dy,
      greaterThan(
        tester.getTopLeft(find.text('Дата получения ответа (копии)')).dy,
      ),
    );
  });

  testWidgets('«Ответ пришёл» — блок ответа в видимой области', (tester) async {
    await harness.pumpSubmissionForm(
      tester,
      CaseFormFixture.edit(focus: SubmissionFormFocus.response),
      surfaceSize: const Size(360, 640),
    );
    await tester.pumpAndSettle();

    final answers = find.text('Ответа пока нет');
    final viewport = tester.getRect(find.byType(Scrollable).first);
    expect(viewport.contains(tester.getCenter(answers)), isTrue);
  });

  testWidgets('«Добавить дату вручения» — фокус на дате вручения', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(
      tester,
      CaseFormFixture.edit(focus: SubmissionFormFocus.deliveredAt),
    );
    await tester.pumpAndSettle();

    final delivered = find.descendant(
      of: find.widgetWithText(DateField, 'Дата вручения'),
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(delivered).focusNode.hasFocus, isTrue);
  });

  testWidgets('удаление: текст с датой и жалобой, загрузка, итог', (
    tester,
  ) async {
    final pending = Completer<Result<AppFailure, Case>>();
    when(() => harness.mocks.deleteSubmission(any()))
        .thenAnswer((_) => pending.future);
    await harness.pumpSubmissionForm(
      tester,
      CaseFormFixture.edit(
        submission: CaseFormFixture.refused,
        track: CaseFormFixture.appealTrack,
      ),
    );

    await tapText(tester, 'Удалить подачу');
    expect(
      find.text(
        '«${CatalogFixture.calc.title}» от 01.09.2026 пропадёт из «Мои '
        'подачи», срок перестанем считать. Жалоба по этому ответу останется '
        'в плане, план отметим как устаревший.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Удалить').last);
    await tester.pump();
    await tester.pump();

    expect(tester.widget<AppButton>(find.byType(AppButton)).isLoading, isTrue);

    pending.complete(Result.success(CaseFormFixture.caseEntity));
    await tester.pumpAndSettle();

    expect(harness.formRouter.results, [
      SubmissionRemoved(CaseFormFixture.caseEntity),
    ]);
  });

  testWidgets('удаление без выхода в плане — без фразы про жалобу', (
    tester,
  ) async {
    await harness.pumpSubmissionForm(tester, CaseFormFixture.edit());

    await tapText(tester, 'Удалить подачу');

    expect(find.textContaining('Жалоба по этому ответу'), findsNothing);
    await tapText(tester, 'Отмена');
    verifyNever(() => harness.mocks.deleteSubmission(any()));
  });

  testWidgets('удаление: сеть — тост с «Повторить»', (tester) async {
    when(() => harness.mocks.deleteSubmission(any()))
        .thenAnswer((_) async => const Result.failure(NoConnectionFailure()));
    await harness.pumpSubmissionForm(tester, CaseFormFixture.edit());

    await tapText(tester, 'Удалить подачу');
    await tapText(tester, 'Удалить');

    expect(
      find.text('Не удалось удалить подачу. Проверьте интернет и повторите'),
      findsOneWidget,
    );
    expect(harness.formRouter.results, isEmpty);
  });
}
