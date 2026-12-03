import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';
import 'package:submissions/domain/my_submissions_builder.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/submissions_fixture.dart';
import '../support/submissions_harness.dart';

void main() {
  late SubmissionsHarness harness;

  setUp(() async => harness = await SubmissionsHarness.setUp());

  MySubmissionsData data([Case? caseEntity]) => MySubmissionsBuilder.build(
    caseEntity: caseEntity ?? SubmissionsFixture.caseEntity(),
    catalog: SubmissionsFixture.catalog,
    plan: SubmissionsFixture.plan,
  );

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('загрузка — шапка и три скелета, без вкладок и кнопки', (
    tester,
  ) async {
    final pending = Completer<Result<AppFailure, MySubmissionsData>>();
    when(() => harness.load(any())).thenAnswer((_) => pending.future);

    await harness.pump(tester, settle: false);

    expect(find.text('Мои подачи'), findsOneWidget);
    expect(find.byType(SubmissionCardSkeleton), findsNWidgets(3));
    expect(find.byType(SegmentedTabs), findsNothing);
    expect(find.text('Отметить подачу'), findsNothing);
    pending.complete(Result.success(data()));
  });

  testWidgets('список: название дела, вкладки со счётчиками, «Активные»', (
    tester,
  ) async {
    harness.whenData(data());
    await harness.pump(tester);

    expect(find.text(SubmissionsFixture.caseTitle), findsOneWidget);
    expect(find.text('Активные 5'), findsOneWidget);
    expect(find.text('С ответом 5'), findsOneWidget);
    expect(find.text('Все'), findsOneWidget);
    expect(find.text('СРОК ВЫШЕЛ'), findsOneWidget);
    expect(find.text('Отметить подачу'), findsOneWidget);
  });

  testWidgets('вкладка «С ответом» — карточки с ответом', (tester) async {
    harness.whenData(data());
    await harness.pump(tester);

    await tapText(tester, 'С ответом 5');

    expect(find.text('ОТПИСКА'), findsOneWidget);
    expect(find.text('УВЕДОМЛЕНИЕ'), findsOneWidget);
    expect(find.text('СРОК ВЫШЕЛ'), findsNothing);
  });

  testWidgets('пустая «Активные» — подпись, вкладки и кнопка остаются', (
    tester,
  ) async {
    harness.whenData(
      data(
        SubmissionsFixture.caseEntity([
          SubmissionsFixture.formalReply,
          SubmissionsFixture.sent,
        ]),
      ),
    );
    await harness.pump(tester);

    // По умолчанию «С ответом» — активных нет.
    expect(find.text('ОТПИСКА'), findsOneWidget);
    await tapText(tester, 'Активные');

    expect(
      find.text('Сейчас ничего не ждём. Ответы — во вкладке «С ответом».'),
      findsOneWidget,
    );
    expect(find.byType(SegmentedTabs), findsOneWidget);
    expect(find.text('Отметить подачу'), findsOneWidget);
  });

  testWidgets('только «Направлено» — пустая «С ответом»', (tester) async {
    harness.whenData(
      data(SubmissionsFixture.caseEntity([SubmissionsFixture.sent])),
    );
    await harness.pump(tester);

    expect(
      find.text(
        'Ответов пока нет. Когда пристав ответит, нажмите на подачу и '
        'отметьте ответ.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('подач нет — EmptyState с «Отметить подачу», без вкладок', (
    tester,
  ) async {
    harness.whenData(data(SubmissionsFixture.caseEntity([])));
    await harness.pump(tester);

    expect(find.text('Подач пока нет'), findsOneWidget);
    expect(find.byType(SegmentedTabs), findsNothing);
    await tapText(tester, 'Отметить подачу');

    expect(harness.router.marks, [SubmissionsFixture.caseId]);
  });

  testWidgets('нет сети — «Повторить» перезапрашивает', (tester) async {
    harness.whenFailure(const NoConnectionFailure());
    await harness.pump(tester);

    expect(find.text('Нет связи'), findsOneWidget);
    expect(
      find.text('Подачи загрузятся, когда интернет вернётся.'),
      findsOneWidget,
    );
    harness.whenData(data());
    await tapText(tester, 'Повторить');

    expect(find.text('Активные 5'), findsOneWidget);
  });

  testWidgets('5xx — «Не удалось загрузить подачи»', (tester) async {
    harness.whenFailure(const NetworkInfraFailure(statusCode: 503));
    await harness.pump(tester);

    expect(find.text('Не удалось загрузить подачи'), findsOneWidget);
    expect(find.text('Попробуйте ещё раз через минуту.'), findsOneWidget);
  });

  testWidgets('404 — «Дело не найдено» · «К списку дел»', (tester) async {
    harness.whenFailure(const CaseNotFoundFailure());
    await harness.pump(tester);

    expect(find.text('Дело не найдено'), findsOneWidget);
    await tapText(tester, 'К списку дел');

    expect(harness.router.casesCalls, 1);
  });

  testWidgets('«Открыть жалобу» — S9 со шагом плана', (tester) async {
    harness.whenData(data());
    await harness.pump(tester);

    await tapText(tester, 'Открыть жалобу');

    expect(harness.router.exits.single.$1, SubmissionsFixture.complaint);
    expect(harness.router.exits.single.$2?.number, 3);
  });

  testWidgets('«Ответ пришёл — отметить» — правка с блоком ответа', (
    tester,
  ) async {
    harness.whenData(data());
    await harness.pump(tester);

    await tapText(tester, 'Ответ пришёл — отметить');

    expect(harness.router.edits.single.focus, SubmissionEditFocus.response);
    expect(harness.router.edits.single.submission.id, SubmissionsFixture.id(3));
  });

  testWidgets('удаление в форме — тост «Подача удалена»', (tester) async {
    harness.whenData(
      data(
        SubmissionsFixture.caseEntity([
          SubmissionsFixture.inTransit,
          SubmissionsFixture.waiting,
        ]),
      ),
    );
    await harness.pump(tester);
    final rest = SubmissionsFixture.caseEntity([SubmissionsFixture.waiting]);
    harness
      ..router.nextOutcome = SubmissionsSubmissionRemoved(rest)
      ..whenData(data(rest));

    await tapText(tester, 'Добавить дату вручения');

    expect(harness.router.edits.single.focus, SubmissionEditFocus.deliveredAt);
    expect(find.text('Подача удалена'), findsOneWidget);
    expect(find.text('Активные 1'), findsOneWidget);
  });

  testWidgets('«Назад» — открывшему, без изменений', (tester) async {
    harness.whenData(data());
    await harness.pump(tester);

    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pumpAndSettle();

    expect(harness.router.backs, [false]);
  });

  testWidgets('360 × 640, крупный шрифт — без переполнения', (tester) async {
    harness.whenData(data());
    await harness.pump(
      tester,
      surfaceSize: const Size(360, 640),
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('ждём без срока — «Срок ответа — до 30 дней» (AG-0054)', (
    tester,
  ) async {
    harness.whenData(
      data(
        SubmissionsFixture.caseEntity([
          SubmissionsFixture.waiting,
          SubmissionsFixture.prosecutor,
        ]),
      ),
    );

    await harness.pump(tester);

    expect(find.text('Срок ответа — до 30 дней'), findsOneWidget);
    expect(find.text('ответ до 12 октября'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/s7_no_term.png'),
    );
  });

  testWidgets('завершённое дело — только чтение (AG-0031, s7-closed)', (
    tester,
  ) async {
    final active = SubmissionsFixture.caseEntity();
    harness.whenData(
      data(
        Case(
          id: active.id,
          title: active.title,
          status: CaseStatus.archived,
          archivedAt: DateTime(2026, 8, 12),
          planStatus: active.planStatus,
          createdAt: active.createdAt,
          updatedAt: active.updatedAt,
          facts: active.facts,
          submissionTracks: active.submissionTracks,
          digest: const CaseDigest(
            debtorShortName: 'Кузнецов Р. М.',
            submissions: 0,
            counts: CaseCounts.zero,
          ),
        ),
      ),
    );

    await harness.pump(tester);

    expect(find.text('Кузнецов Р. М. · завершено 12 августа'), findsOneWidget);
    expect(
      find.text(
        'Дело завершено 12 августа. Сроки не считаем, напоминаний нет.',
      ),
      findsOneWidget,
    );
    expect(find.text('Отметить подачу'), findsNothing);
    expect(find.text('Открыть жалобу'), findsNothing);
    expect(find.text('Ответ пришёл — отметить'), findsNothing);
    expect(find.text('срок не идёт'), findsWidgets);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/s7_closed.png'),
    );

    await tester.tap(find.byType(SubmissionCard).first);
    await tester.pumpAndSettle();
    expect(harness.router.edits, isEmpty);
  });
}
