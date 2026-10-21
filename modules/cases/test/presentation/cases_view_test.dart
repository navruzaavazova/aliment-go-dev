import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';

void main() {
  late CasesHarness harness;

  setUp(() async => harness = await CasesHarness.setUp());

  CasesOverview overview(
    List<CaseSummary> cases, {
    LocalIntakeDraft? draft,
    bool isGuest = false,
  }) => CasesBuilder.build(
    cases: cases,
    draft: draft,
    lastOpened: const {},
    isGuest: isGuest,
  );

  void whenOverview(CasesOverview value) =>
      when(() => harness.load(any()))
          .thenAnswer((_) async => Result.success(value));

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('загрузка — шапка и три скелета, без «Сейчас» и кнопки', (
    tester,
  ) async {
    final pending = Completer<Result<AppFailure, CasesOverview>>();
    when(() => harness.load(any())).thenAnswer((_) => pending.future);

    await harness.pumpCases(tester, settle: false);

    expect(find.text('Мои дела'), findsOneWidget);
    expect(find.byType(CaseCardSkeleton), findsNWidgets(3));
    expect(find.byType(NowCard), findsNothing);
    expect(find.text('Новое дело'), findsNothing);
    pending.complete(Result.success(overview(const [])));
  });

  testWidgets('пусто — «Пока нет ни одного дела» и «Что понадобится»', (
    tester,
  ) async {
    whenOverview(overview(const []));

    await harness.pumpCases(tester);

    expect(find.text('Пока нет ни одного дела'), findsOneWidget);
    expect(find.text('ЧТО ПОНАДОБИТСЯ'), findsOneWidget);
    expect(find.text('У меня уже есть аккаунт'), findsNothing);
  });

  testWidgets('гость — «У меня уже есть аккаунт» ведёт на вход', (
    tester,
  ) async {
    whenOverview(overview(const [], isGuest: true));

    await harness.pumpCases(tester);
    await tapText(tester, 'У меня уже есть аккаунт');

    expect(harness.router.calls, ['login']);
  });

  testWidgets('нет связи — «Повторить» перезапрашивает', (tester) async {
    when(() => harness.load(any()))
        .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));

    await harness.pumpCases(tester);
    expect(find.text('Нет связи'), findsOneWidget);

    whenOverview(overview([summary('a')]));
    await tapText(tester, 'Повторить');

    expect(find.text('Дело a'), findsOneWidget);
  });

  testWidgets('одно дело без повода — полная карточка, без «Сейчас»', (
    tester,
  ) async {
    whenOverview(overview([summary('a')]));

    await harness.pumpCases(tester);

    expect(find.byType(NowCard), findsNothing);
    expect(find.text('ДЕЛА · 1'), findsOneWidget);
    expect(tester.widget<CaseCard>(find.byType(CaseCard)).isCompact, isFalse);
    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Новое дело'),
    );
    expect(button.variant, ButtonVariant.primaryGlow);
  });

  testWidgets('«Сейчас»: нужны данные — заголовок, кнопка ведёт на S8', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          action: const NextAction(
            kind: NextActionKind.missingData,
            turnId: 't1',
            documents: 3,
          ),
        ),
      ]),
    );

    await harness.pumpCases(tester);

    expect(find.text('СЕЙЧАС'), findsOneWidget);
    expect(find.text('Дозаполните 3 документа'), findsOneWidget);
    expect(find.text('НУЖНЫ ДАННЫЕ'), findsOneWidget);
    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Новое дело'),
    );
    expect(button.variant, ButtonVariant.secondary);

    await tapText(tester, 'Дозаполнить');

    expect(harness.router.calls, ['plan:a:t1']);
  });

  testWidgets('несколько дел — компактные карточки, «Ещё N» и шит', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          action: const NextAction(
            kind: NextActionKind.responseOverdue,
            templateId: 'complaint_osp_head',
          ),
        ),
        summary('b', kind: NextActionKind.planStale),
        summary('c'),
      ]),
    );

    await harness.pumpCases(tester);

    expect(find.byIcon(AlgIcons.error), findsOneWidget);
    expect(find.text('Пристав не ответил в срок'), findsOneWidget);
    expect(
      tester
          .widgetList<CaseCard>(find.byType(CaseCard))
          .every((card) => card.isCompact),
      isTrue,
    );

    await tapText(tester, 'Ещё 1 дело требует действия');

    expect(find.text('Требуют действия · 2'), findsOneWidget);
    expect(find.text('срок ответа вышел'), findsOneWidget);
    expect(find.text('план устарел'), findsOneWidget);

    await tapText(tester, 'Обновить план');

    expect(harness.router.calls, ['situation:b']);
  });

  testWidgets('шит: карточка вне кнопки — S3 дела', (tester) async {
    whenOverview(
      overview([
        summary('a', kind: NextActionKind.missingData),
        summary('b', kind: NextActionKind.planStale),
      ]),
    );

    await harness.pumpCases(tester);
    await tapText(tester, 'Ещё 1 дело требует действия');
    await tapText(tester, 'план устарел');

    expect(harness.router.calls, ['case:b']);
  });

  testWidgets('анкета без дела — «Закончите анкету» и карточка-черновик', (
    tester,
  ) async {
    whenOverview(
      overview(const [], draft: const LocalIntakeDraft(finished: false)),
    );

    await harness.pumpCases(tester);

    expect(find.text('Закончите анкету'), findsOneWidget);
    expect(find.text('ЧЕРНОВИК'), findsOneWidget);

    await tapText(tester, 'Продолжить');

    expect(harness.router.calls, ['intake']);
  });

  testWidgets('карточка дела — S3', (tester) async {
    whenOverview(overview([summary('a')]));

    await harness.pumpCases(tester);
    await tapText(tester, 'Дело a');

    expect(harness.router.calls, ['case:a']);
  });

  testWidgets('«Новое дело» без сети — тост, анкета не открывается', (
    tester,
  ) async {
    whenOverview(overview([summary('a')]));
    when(() => harness.startNew(any())).thenAnswer(
      (_) async =>
          const Result.success(StartNewFailed(StartNewFailure.noConnection)),
    );

    await harness.pumpCases(tester);
    await tester.tap(find.text('Новое дело'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Нет сети. Проверьте подключение'), findsOneWidget);
    expect(harness.router.calls, isEmpty);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });
}
