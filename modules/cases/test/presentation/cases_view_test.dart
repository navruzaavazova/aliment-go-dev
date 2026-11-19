import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/cases_builder.dart';
import 'package:cases/domain/entities/case_action.dart';
import 'package:cases/domain/entities/cases_overview.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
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
    Set<String> transferred = const <String>{},
    bool isGuest = false,
  }) => CasesBuilder.build(
    cases: cases,
    draft: draft,
    transferred: transferred,
    today: DateTime(2026, 10, 20),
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

  testWidgets('аватар в шапке — профиль у гостя и вошедшего (D71)', (
    tester,
  ) async {
    for (final isGuest in <bool>[true, false]) {
      whenOverview(overview(const [], isGuest: isGuest));
      await harness.pumpCases(tester);

      await tester.tap(find.bySemanticsLabel('Профиль'));
      await tester.pump();
    }

    expect(harness.router.calls, ['profile', 'profile']);
  });

  Future<void> expectGolden(String name) => expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  CasesOverview stale(CasesStaleReason reason) => CasesBuilder.build(
    cases: [summary('a', digest: digest())],
    draft: null,
    transferred: const <String>{},
    today: DateTime(2026, 10, 20),
    isGuest: false,
    staleReason: reason,
  );

  /// Тост уходит сам — таймер не должен пережить тест.
  Future<void> dismissToast(WidgetTester tester) async {
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  }

  group('служебные состояния (AG-0031, Д-104)', () {
    testWidgets('нет сети, кэша нет — «Нет соединения», без «Новое дело»', (
      tester,
    ) async {
      when(() => harness.load(any()))
          .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));

      await harness.pumpCases(tester);

      expect(find.text('Нет соединения'), findsOneWidget);
      expect(find.text('Проверьте интернет и повторите.'), findsOneWidget);
      expect(find.text('Новое дело'), findsNothing);
      await expectGolden('s2_offline');

      whenOverview(overview([summary('a')]));
      await tapText(tester, 'Повторить');

      expect(find.text('Дело a'), findsOneWidget);
    });

    testWidgets('5xx, кэша нет — «Не удалось загрузить дела»', (tester) async {
      when(() => harness.load(any())).thenAnswer(
        (_) async => Result.failure(const NetworkInfraFailure(statusCode: 503)),
      );

      await harness.pumpCases(tester);

      expect(find.text('Не удалось загрузить дела'), findsOneWidget);
      expect(find.text('Попробуйте ещё раз через минуту.'), findsOneWidget);
      expect(find.text('Новое дело'), findsNothing);
      await expectGolden('s2_server');
    });

    testWidgets('нет сети, есть кэш — список и тост «из сохранённого»', (
      tester,
    ) async {
      whenOverview(stale(CasesStaleReason.offline));

      await harness.pumpCases(tester, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Дело a'), findsOneWidget);
      expect(
        find.text('Нет связи — показываем последнее сохранённое'),
        findsOneWidget,
      );
      expect(find.text('Новое дело'), findsOneWidget);
      await expectGolden('s2_cached_offline');

      // «Повторить» в тосте — перезапрос.
      whenOverview(overview([summary('a')]));
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();
      verify(() => harness.load(any())).called(2);
      await dismissToast(tester);
    });

    testWidgets('5xx, есть кэш — список и тост «Не удалось обновить дела»', (
      tester,
    ) async {
      whenOverview(stale(CasesStaleReason.serverError));

      await harness.pumpCases(tester, settle: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Дело a'), findsOneWidget);
      expect(find.text('Не удалось обновить дела'), findsOneWidget);
      await dismissToast(tester);
    });
  });

  NextAction overdue({String? templateId = 'complaint_osp_head'}) => NextAction(
    kind: NextActionKind.responseOverdue,
    turnId: 't1',
    templateId: templateId,
    inPlan: true,
    dueAt: DateTime(2026, 9, 30),
  );

  Future<CaseCard> cardOf(WidgetTester tester, String title) async {
    // Название дела есть и в строке дела «Сейчас» (D78) — ищем в карточке.
    final text = find.descendant(
      of: find.byType(CaseCard),
      matching: find.text(title),
    );
    await tester.scrollUntilVisible(
      text,
      200,
      scrollable: find.byType(Scrollable).first,
    );

    return tester.widget<CaseCard>(
      find.ancestor(of: text, matching: find.byType(CaseCard)).first,
    );
  }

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

  testWidgets('баннера «План устарел» на S2 нет (SPEC §4)', (tester) async {
    whenOverview(overview([summary('a', kind: NextActionKind.planStale)]));

    await harness.pumpCases(tester);

    expect(find.byType(InfoBanner), findsNothing);
    expect(find.text('Обновите план'), findsOneWidget);
  });

  testWidgets('карточка во всех состояниях — пилюля и подпись (SPEC §1, §5)', (
    tester,
  ) async {
    final debtor = digest();
    whenOverview(
      overview([
        summary('overdue', action: overdue(), digest: debtor),
        summary(
          'refusal',
          action: appeal(dueAt: DateTime(2026, 10, 22)),
          digest: debtor,
        ),
        summary(
          'ruling',
          action: appeal(
            reason: ExitReason.ruling,
            dueAt: DateTime(2026, 10, 25),
          ),
          digest: debtor,
        ),
        summary(
          'reply',
          action: appeal(reason: ExitReason.certificate),
          digest: debtor,
        ),
        summary(
          'reply-out',
          action: appeal(reason: ExitReason.formalReply, inPlan: false),
          digest: debtor,
        ),
        summary('uk157', action: appeal(), digest: debtor),
        summary(
          'expired',
          action: appeal(dueAt: DateTime(2026, 10, 10)),
          digest: debtor,
        ),
        summary('stop', kind: NextActionKind.stop, digest: debtor),
        summary(
          'fields',
          action: const NextAction(
            kind: NextActionKind.missingData,
            documents: 3,
          ),
          digest: debtor,
        ),
        summary(
          'ready',
          action: const NextAction(
            kind: NextActionKind.readyToSubmit,
            documents: 5,
          ),
          digest: debtor,
        ),
        summary(
          'stale',
          kind: NextActionKind.planStale,
          digest: digest(factsUpdatedAt: DateTime(2026, 9, 18, 12)),
        ),
        summary('busy', activeTurnId: 'turn-2', digest: debtor),
        summary(
          'wait',
          digest: digest(
            awaitingReply: 1,
            nearestReply: nearestReply(DateTime(2026, 10, 12)),
          ),
        ),
        summary('transit', digest: digest(awaitingReply: 1)),
        summary(
          'draft',
          status: CaseStatus.draft,
          digest: digest(debtor: null),
        ),
      ]),
    );

    await harness.pumpCases(tester);

    const expected = {
      'overdue': ('СРОК ВЫШЕЛ', 'Иванов П. А. · ответа нет с 30 сентября'),
      'refusal': ('ОТКАЗ', 'Иванов П. А. · жалобу до 22 октября'),
      'ruling': ('ОПРЕДЕЛЕНИЕ', 'Иванов П. А. · жалобу в суд до 25 октября'),
      'reply': ('ОТПИСКА', 'Иванов П. А. · жалоба добавлена в план'),
      'reply-out': ('ОТПИСКА', 'Иванов П. А. · можно обжаловать'),
      'uk157': ('ОТКАЗ', 'Иванов П. А. · жалоба без срока'),
      'expired': ('ОТКАЗ', 'Иванов П. А. · срок жалобы истёк 10 октября'),
      'stop': ('НУЖЕН ЮРИСТ', 'Иванов П. А. · дальше нужен юрист'),
      'fields': ('НУЖНЫ ДАННЫЕ', 'Иванов П. А. · 3 документа ждут данных'),
      'ready': ('К ПОДАЧЕ', 'Иванов П. А. · 5 документов не поданы'),
      'stale': ('ПЛАН УСТАРЕЛ', 'Иванов П. А. · факты изменились 18 сентября'),
      'busy': ('ИДЁТ РАЗБОР', 'Иванов П. А. · собираем план'),
      'wait': ('ЖДЁМ ОТВЕТ', 'Иванов П. А. · ответ до 12 октября'),
      'transit': ('ЖДЁМ ОТВЕТ', 'Иванов П. А. · письмо в пути · срок не идёт'),
      'draft': ('ЧЕРНОВИК', 'анкета на другом устройстве · плана нет'),
    };

    for (final MapEntry(:key, value: (pill, subtitle)) in expected.entries) {
      final card = await cardOf(tester, 'Дело $key');
      expect(card.subtitle, subtitle, reason: key);
      expect(card.isCompact, isTrue, reason: key);
      expect(
        find.descendant(of: find.byWidget(card), matching: find.text(pill)),
        findsOneWidget,
        reason: key,
      );
      expect(card.hasErrorBorder, key == 'overdue', reason: key);
      expect(card.isSubtitleError, key == 'overdue', reason: key);
    }
  });

  testWidgets('отписка со сроком — отписка и в карточке, и в «Сейчас»', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          action: appeal(
            reason: ExitReason.formalReply,
            dueAt: DateTime(2026, 10, 25),
          ),
          digest: digest(),
        ),
        summary('b'),
      ]),
    );

    await harness.pumpCases(tester);

    expect(
      tester.widget<NowCard>(find.byType(NowCard)).title,
      'Подайте жалобу начальнику ОСП',
    );
    expect(
      (await cardOf(tester, 'Дело a')).subtitle,
      'Иванов П. А. · жалоба добавлена в план',
    );
  });

  testWidgets('счётчики: не больше двух, по приоритету (SPEC §2)', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          action: overdue(),
          planStatus: PlanStatus.stale,
          digest: digest(appeals: 1, missingData: 2, awaitingReply: 1),
        ),
        summary('b', kind: NextActionKind.stop, digest: digest(appeals: 2)),
      ]),
    );

    await harness.pumpCases(tester);

    expect((await cardOf(tester, 'Дело a')).counters, [
      '1 жалоба',
      '2 ждут данных',
    ]);
    expect((await cardOf(tester, 'Дело b')).counters, isEmpty);
  });

  testWidgets('полная · ждём ответ — прогресс, мета и «N подач» (Д-94)', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          digest: digest(
            submissions: 3,
            awaitingReply: 2,
            nearestReply: nearestReply(DateTime(2026, 10, 12)),
          ),
        ),
      ]),
    );

    await harness.pumpCases(tester);

    final card = await cardOf(tester, 'Дело a');
    expect(card.isCompact, isFalse);
    expect(card.subtitle, 'Иванов П. А. · 3 подачи');
    expect(card.progress, 5 / 16);
    expect(card.metaStart, '5 из 16 рабочих дней');
    expect(card.metaEnd, 'ответ до 12 октября');
    expect(find.byType(WaitBadge), findsOneWidget);
  });

  testWidgets('полная · определение — «N из 10 суток» и «жалобу до»', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary(
          'a',
          action: appeal(
            reason: ExitReason.ruling,
            dueAt: DateTime(2026, 10, 25),
            deadlineKind: TrackDeadlineKind.calendarDays,
            deadlineTotal: 10,
            elapsed: 4,
          ),
          digest: digest(submissions: 1),
        ),
      ]),
    );

    await harness.pumpCases(tester);

    final card = await cardOf(tester, 'Дело a');
    expect(card.subtitle, 'Иванов П. А. · 1 подача');
    expect(card.metaStart, '4 из 10 суток');
    expect(card.metaEnd, 'жалобу до 25 октября');
  });

  testWidgets('полная · все письма в пути и нужны данные — без прогресса', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary('a', digest: digest(awaitingReply: 2, submissions: 2)),
      ]),
    );

    await harness.pumpCases(tester);

    final card = await cardOf(tester, 'Дело a');
    expect(card.subtitle, 'Иванов П. А. · письма в пути · срок не идёт');
    expect(card.progress, isNull);
    expect(card.metaStart, isNull);
  });

  testWidgets('должника нет — подпись без «{должник} ·»', (tester) async {
    whenOverview(
      overview([
        summary('a', kind: NextActionKind.stop, digest: digest(debtor: null)),
      ]),
    );

    await harness.pumpCases(tester);

    expect((await cardOf(tester, 'Дело a')).subtitle, 'дальше нужен юрист');
  });

  testWidgets('перенесённое из гостя — «Последнее изменённое»', (tester) async {
    whenOverview(overview([summary('a'), summary('b')], transferred: {'a'}));

    await harness.pumpCases(tester);

    expect((await cardOf(tester, 'Дело a')).eyebrow, 'Последнее изменённое');
    expect((await cardOf(tester, 'Дело b')).eyebrow, isNull);
  });

  group('«Сейчас» по уровням (AG-0045 SPEC §3–4)', () {
    Future<NowCard> pumpNow(WidgetTester tester, CaseSummary value) async {
      whenOverview(overview([value]));
      await harness.pumpCases(tester);

      return tester.widget<NowCard>(find.byType(NowCard));
    }

    const label = 'Дело a · Иванов П. А.';
    final cases =
        <String, (CaseSummary, String, String, String?, NowCardTone, IconData)>{
          'overdue': (
            summary('a', action: overdue(), digest: digest()),
            label,
            'Подайте жалобу начальнику ОСП',
            'Пристав не ответил в срок — срок вышел 30 сентября.',
            NowCardTone.urgent,
            AlgIcons.error,
          ),
          'overdue без срока': (
            summary(
              'a',
              action: const NextAction(kind: NextActionKind.responseOverdue),
              digest: digest(),
            ),
            label,
            'Подайте жалобу начальнику ОСП',
            'Пристав не ответил в срок.',
            NowCardTone.urgent,
            AlgIcons.error,
          ),
          'refusal': (
            summary(
              'a',
              action: appeal(dueAt: DateTime(2026, 10, 22)),
              digest: digest(),
            ),
            label,
            'Подайте жалобу на отказ до 22 октября',
            'Пришёл отказ. Жалоба на отказ — в течение 10 рабочих дней. '
                'Документ добавлен в план.',
            NowCardTone.urgent,
            AlgIcons.markEmailUnread,
          ),
          'ruling': (
            summary(
              'a',
              action: appeal(
                reason: ExitReason.ruling,
                dueAt: DateTime(2026, 10, 25),
              ),
              digest: digest(),
            ),
            label,
            'Подайте жалобу в суд до 25 октября',
            'Пришло определение. Срок в сутках, выходные считаются. '
                'Документ добавлен в план.',
            NowCardTone.urgent,
            AlgIcons.markEmailUnread,
          ),
          'отписка не в плане': (
            summary(
              'a',
              action: appeal(reason: ExitReason.notice, inPlan: false),
              digest: digest(),
            ),
            label,
            'Подайте жалобу начальнику ОСП',
            'Пришла отписка — это основание для жалобы.',
            NowCardTone.urgent,
            AlgIcons.markEmailUnread,
          ),
          '157 УК': (
            summary('a', action: appeal(), digest: digest()),
            label,
            'Обжалуйте отказ',
            'Пришёл отказ. Обжаловать можно в любое время — прокурору '
                'или в суд. Документ добавлен в план.',
            NowCardTone.urgent,
            AlgIcons.markEmailUnread,
          ),
          'срок жалобы истёк': (
            summary(
              'a',
              action: appeal(dueAt: DateTime(2026, 10, 10)),
              digest: digest(),
            ),
            label,
            'Подайте жалобу и попросите восстановить срок',
            'Срок жалобы истёк 10 октября. Жалобу всё ещё можно подать — '
                'вместе с просьбой восстановить срок. Документ добавлен '
                'в план.',
            NowCardTone.urgent,
            AlgIcons.markEmailUnread,
          ),
          'stop': (
            summary('a', kind: NextActionKind.stop, digest: digest()),
            label,
            'Обратитесь к юристу',
            'Ситуация выходит за рамки плана. Покажем, к кому обратиться.',
            NowCardTone.urgent,
            AlgIcons.gavel,
          ),
          'нужны данные': (
            summary(
              'a',
              action: const NextAction(
                kind: NextActionKind.missingData,
                documents: 3,
              ),
              digest: digest(readyToSubmit: 2),
            ),
            label,
            'Дозаполните 3 документа',
            '2 документа уже готовы.',
            NowCardTone.regular,
            AlgIcons.error,
          ),
          'нужны данные, готовых нет, без должника': (
            summary(
              'a',
              action: const NextAction(
                kind: NextActionKind.missingData,
                documents: 1,
              ),
              digest: digest(debtor: null),
            ),
            'Дело a',
            'Дозаполните 1 документ',
            null,
            NowCardTone.regular,
            AlgIcons.error,
          ),
          'к подаче': (
            summary(
              'a',
              action: const NextAction(
                kind: NextActionKind.readyToSubmit,
                documents: 5,
              ),
              digest: digest(),
            ),
            label,
            'Подайте 5 готовых документов',
            'Скачайте, подайте и отметьте дату — с неё начнём считать срок.',
            NowCardTone.regular,
            AlgIcons.error,
          ),
          'план устарел': (
            summary(
              'a',
              kind: NextActionKind.planStale,
              digest: digest(factsUpdatedAt: DateTime(2026, 9, 18, 12)),
            ),
            label,
            'Обновите план',
            'Факты изменились 18 сентября — план собран до этого. '
                'Пересобрать займёт около 20 секунд.',
            NowCardTone.regular,
            AlgIcons.error,
          ),
          'своё название': (
            summary(
              'a',
              kind: NextActionKind.stop,
              customTitle: 'Алименты на Машу',
              digest: digest(),
            ),
            'Алименты на Машу · Иванов П. А.',
            'Обратитесь к юристу',
            'Ситуация выходит за рамки плана. Покажем, к кому обратиться.',
            NowCardTone.urgent,
            AlgIcons.gavel,
          ),
        };

    for (final MapEntry(
          :key,
          value: (value, caseLabel, title, text, tone, icon),
        )
        in cases.entries) {
      testWidgets(key, (tester) async {
        final card = await pumpNow(tester, value);

        expect(card.caseLabel, caseLabel);
        expect(card.title, title);
        expect(card.text, text);
        expect(card.tone, tone);
        if (tone == NowCardTone.urgent) expect(card.icon, icon);
        // Дело — только строкой сверху, не в пояснении (SPEC §7).
        expect(card.text ?? '', isNot(contains('Дело a')));
      });
    }
  });

  testWidgets('«Сейчас» без долгого нажатия; дело есть в «Дела · N»', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary('a', kind: NextActionKind.stop, digest: digest()),
        summary('b'),
      ]),
    );

    await harness.pumpCases(tester);

    expect(find.text('ДЕЛА · 2'), findsOneWidget);
    expect(
      tester
          .widgetList<CaseCard>(find.byType(CaseCard))
          .map((card) => card.title),
      contains('Дело a'),
    );

    await tester.longPress(find.text('Обратитесь к юристу'));
    await tester.pumpAndSettle();

    expect(find.byType(ActionMenuSheet<CaseAction>), findsNothing);
    expect(harness.router.calls, isEmpty);
  });

  testWidgets('«Сейчас»: нужны данные — кнопка ведёт на S8', (tester) async {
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
    final button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'Новое дело'),
    );
    expect(button.variant, ButtonVariant.secondary);

    await tapText(tester, 'Дозаполнить');

    expect(harness.router.calls, ['plan:a:t1']);
  });

  testWidgets('несколько дел — порядок списка, «Ещё N» и шит (П-1, П-5)', (
    tester,
  ) async {
    whenOverview(
      overview([
        summary('c'),
        summary('b', kind: NextActionKind.planStale),
        summary('a', action: overdue(), digest: digest()),
        summary('w', digest: digest(awaitingReply: 1)),
      ]),
    );

    await harness.pumpCases(tester);

    expect(
      tester
          .widgetList<CaseCard>(find.byType(CaseCard))
          .map((card) => card.title),
      ['Дело a', 'Дело b', 'Дело w', 'Дело c'],
    );
    expect(
      tester.widget<NowCard>(find.byType(NowCard)).title,
      'Подайте жалобу начальнику ОСП',
    );

    await tapText(tester, 'Ещё 1 дело требует действия');

    expect(find.text('Требуют действия · 2'), findsOneWidget);
    final sheetCards = tester
        .widgetList<CaseCard>(
          find.descendant(
            of: find.byType(SheetFrame),
            matching: find.byType(CaseCard),
          ),
        )
        .toList();
    expect(sheetCards.map((card) => card.subtitle), [
      'ответа нет с 30 сентября',
      'факты изменились 1 октября',
    ]);
    expect(sheetCards.map((card) => card.hasErrorBorder), [true, false]);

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
    await tapText(tester, 'факты изменились 1 октября');

    expect(harness.router.calls, ['case:b']);
  });

  testWidgets('анкета без дела — черновик с шагом, «Сейчас» нет', (
    tester,
  ) async {
    whenOverview(
      overview(
        const [],
        draft: const LocalIntakeDraft(finished: false, step: 2),
      ),
    );

    await harness.pumpCases(tester);

    expect(find.byType(NowCard), findsNothing);
    expect(find.text('ЧЕРНОВИК'), findsOneWidget);
    expect(find.text('анкета 2 из 7 · плана нет'), findsOneWidget);

    await tapText(tester, 'анкета 2 из 7 · плана нет');

    expect(harness.router.calls, ['intake']);
  });

  testWidgets('карточка дела — S3, идёт разбор — S6', (tester) async {
    whenOverview(
      overview([summary('a'), summary('b', activeTurnId: 'turn-2')]),
    );

    await harness.pumpCases(tester);
    await tapText(tester, 'Дело a');
    await tapText(tester, 'Дело b');

    expect(harness.router.calls, ['case:a', 'turn:b:turn-2']);
  });

  testWidgets('360 × 640 и удвоенное название — без переполнения', (
    tester,
  ) async {
    const long =
        'Пристав бездействует, производство не возбуждено, должник скрывает '
        'доход и не платит алименты уже полгода';
    whenOverview(
      overview(
        [
          CaseSummary(
            id: 'a',
            title: '$long $long',
            status: CaseStatus.active,
            planStatus: PlanStatus.stale,
            nextAction: overdue(),
            digest: digest(
              debtor: 'Константинопольский-Преображенский А. А.',
              appeals: 12,
              missingData: 11,
            ),
            createdAt: DateTime.utc(2026, 9),
            updatedAt: DateTime.utc(2026, 10),
          ),
          summary('b', digest: digest(awaitingReply: 1)),
        ],
        transferred: {'a'},
      ),
    );

    await harness.pumpCases(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect((await cardOf(tester, '$long $long')).counters, [
      '12 жалоб',
      '11 ждут данных',
    ]);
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

  group('действия с делом (AG-0031)', () {
    setUpAll(() {
      registerFallbackValue(
        const SetCaseArchivedParams(caseId: 'c', isArchived: true),
      );
      registerFallbackValue(const RenameCaseParams(caseId: 'c', title: null));
    });

    CaseSummary active(String id, String title) => CaseSummary(
      id: id,
      title: title,
      status: CaseStatus.active,
      planStatus: PlanStatus.actual,
      nextAction: const NextAction(kind: NextActionKind.missingData),
      digest: digest(
        planVersion: 2,
        documents: 14,
        submissions: 5,
        missingData: 3,
      ),
      createdAt: DateTime.utc(2026, 9),
      updatedAt: DateTime.utc(2026, 10),
    );

    CaseSummary archived(String id, String title, String debtor, DateTime at) =>
        CaseSummary(
          id: id,
          title: title,
          status: CaseStatus.archived,
          archivedAt: at,
          planStatus: PlanStatus.actual,
          digest: digest(debtor: debtor),
          createdAt: DateTime.utc(2026),
          updatedAt: at,
        );

    final pristav = active('a', 'Пристав бездействует');
    final dolg = active('b', 'Долг вырос');
    final closed = [
      archived(
        'x',
        'Задолженность взыскана',
        'Кузнецов Р. М.',
        DateTime(2026, 8, 12),
      ),
      archived('y', 'Розыск должника', 'Орлов В. Н.', DateTime(2026, 3, 3)),
    ];

    Future<void> longPress(WidgetTester tester, String title) async {
      await tester.longPress(find.widgetWithText(CaseCard, title));
      await tester.pumpAndSettle();
    }

    testWidgets('долгое нажатие — шит «Действия с делом» (s2-menu)', (
      tester,
    ) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);

      await longPress(tester, 'Пристав бездействует');

      expect(find.byType(ActionMenuSheet<CaseAction>), findsOneWidget);
      expect(find.text('Переименовать'), findsOneWidget);
      expect(find.text('Завершить дело'), findsOneWidget);
      expect(find.text('Удалить дело'), findsOneWidget);
      await expectGolden('s2_menu');
    });

    testWidgets('анкета без дела — «Новое дело» · «Удалить анкету»', (
      tester,
    ) async {
      // Ветка «Не возбуждено» или «Окончено» — пять шагов (D73).
      const draft = LocalIntakeDraft(finished: false, step: 3, stepCount: 5);
      whenOverview(overview([dolg], draft: draft));
      await harness.pumpCases(tester);

      await longPress(tester, 'Новое дело');

      expect(find.text('анкета, 3 из 5 шагов'), findsOneWidget);
      expect(find.text('Удалить анкету'), findsOneWidget);
      await expectGolden('s2_draft_menu');

      await tapText(tester, 'Удалить анкету');

      expect(find.text('Удалить анкету?'), findsOneWidget);
      expect(find.text('Анкета, 3 из 5 шагов'), findsOneWidget);
      expect(find.text('Скачанные .docx на телефоне останутся.'), findsNothing);
      await expectGolden('s2_draft_delete');
    });

    testWidgets('удаление: диалог с числами, тост, «Отменить» (delete)', (
      tester,
    ) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);
      await longPress(tester, 'Пристав бездействует');

      await tapText(tester, 'Удалить дело');

      expect(find.text('Удалить дело?'), findsOneWidget);
      expect(find.text('План, версия 2'), findsOneWidget);
      expect(find.text('14 документов'), findsOneWidget);
      expect(find.text('5 подач и их сроки'), findsOneWidget);
      expect(find.text('История и факты дела'), findsOneWidget);
      await expectGolden('s2_delete');

      await tester.tap(find.text('Удалить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Пристав бездействует'), findsNothing);
      expect(find.text('Дело удалено'), findsOneWidget);

      await tester.tap(find.text('Отменить'));
      await tester.pumpAndSettle();

      expect(find.text('Пристав бездействует'), findsOneWidget);
      expect(harness.removals.sent, isEmpty);
    });

    testWidgets('тост удаления закрылся — запрос ушёл', (tester) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);
      await longPress(tester, 'Пристав бездействует');
      await tapText(tester, 'Удалить дело');
      await tester.tap(find.text('Удалить'));
      await tester.pump();

      whenOverview(overview([dolg]));
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(harness.removals.sent, [const CaseDeletion('a')]);
      expect(find.text('Пристав бездействует'), findsNothing);
    });

    testWidgets('ушли с S2 — тост «Отменить» снят, удаление ушло', (
      tester,
    ) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);
      await longPress(tester, 'Пристав бездействует');
      await tapText(tester, 'Удалить дело');
      await tester.tap(find.text('Удалить'));
      await tester.pump();
      expect(find.text('Дело удалено'), findsOneWidget);

      // S3 поверх S2: страница, а не диалог.
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator).first)
            .push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Дело удалено'), findsNothing);
      expect(harness.removals.sent, [const CaseDeletion('a')]);
    });

    testWidgets('завершение: диалог «Завершить дело?» (close)', (tester) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);
      await longPress(tester, 'Пристав бездействует');

      await tapText(tester, 'Завершить дело');

      expect(find.text('Завершить дело?'), findsOneWidget);
      await expectGolden('s2_close');

      when(() => harness.setArchived(any()))
          .thenAnswer((_) async => Result.success(caseEntity(id: 'a')));
      whenOverview(overview([dolg, closed.first]));
      await tester.tap(find.text('Завершить'));
      await tester.pumpAndSettle();

      expect(find.text('Дело завершено'), findsOneWidget);
      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();
    });

    testWidgets('переименование: шит, ошибка — шит и текст на месте', (
      tester,
    ) async {
      whenOverview(overview([pristav, dolg]));
      await harness.pumpCases(tester);
      await longPress(tester, 'Пристав бездействует');

      await tapText(tester, 'Переименовать');

      expect(find.text('Название дела'), findsOneWidget);
      expect(
        find.text('Видно только вам. План и документы не меняются.'),
        findsOneWidget,
      );
      // Своего названия нет — ссылки «Вернуть» нет.
      expect(find.text('Вернуть название из плана'), findsNothing);
      await expectGolden('s2_rename');

      when(() => harness.rename(any()))
          .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));
      await tester.enterText(find.byType(EditableText), 'Иванов, Тверской ОСП');
      await tester.pump();
      await tester.tap(find.text('Сохранить'));
      await tester.pump();
      // Кнопка выходит из загрузки анимацией — снимок после неё.
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Название дела'), findsOneWidget);
      expect(find.text('Иванов, Тверской ОСП'), findsOneWidget);
      expect(find.text('Не удалось сохранить название'), findsOneWidget);
      await expectGolden('s2_rename_error');
      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();
    });

    testWidgets('«Завершённые»: свёрнуты, раскрываются (s2-closed)', (
      tester,
    ) async {
      whenOverview(overview([pristav, dolg, ...closed]));
      await harness.pumpCases(tester);

      expect(find.text('ДЕЛА · 2'), findsOneWidget);
      expect(find.text('ЗАВЕРШЁННЫЕ · 2'), findsOneWidget);
      expect(find.text('Задолженность взыскана'), findsNothing);

      await tapText(tester, 'ЗАВЕРШЁННЫЕ · 2');

      expect(find.text('Задолженность взыскана'), findsOneWidget);
      expect(
        find.text('Кузнецов Р. М. · завершено 12 августа'),
        findsOneWidget,
      );
      expect(harness.prefs.collapsed, isFalse);
      await expectGolden('s2_closed');
    });

    testWidgets('только завершённые — Д-105, раскрыты, «Новое дело»', (
      tester,
    ) async {
      whenOverview(overview(closed));
      await harness.pumpCases(tester);

      expect(find.text('Дел в работе нет'), findsOneWidget);
      expect(find.text('Задолженность взыскана'), findsOneWidget);
      expect(find.text('Новое дело'), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandLess), findsNothing);
      await expectGolden('s2_closed_only');

      await tapText(tester, 'Задолженность взыскана');

      expect(harness.router.calls, ['case:x']);
    });
  });
}
