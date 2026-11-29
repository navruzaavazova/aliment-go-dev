import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_hub_data.dart';
import 'package:cases/domain/failures/case_hub_offline_failure.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/cases_fixture.dart';
import '../support/cases_harness.dart';
import '../support/hub_fixture.dart';

void main() {
  late CasesHarness harness;

  setUp(() async => harness = await CasesHarness.setUp());

  void whenData(CaseHubData data) =>
      when(() => harness.loadHub(any()))
          .thenAnswer((_) async => Result.success(data));

  Future<void> tapText(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('загрузка — шапка «Дело», скелеты', (tester) async {
    final pending = Completer<Result<AppFailure, CaseHubData>>();
    when(() => harness.loadHub(any())).thenAnswer((_) => pending.future);

    await harness.pumpHub(tester, settle: false);

    expect(find.text('Дело'), findsOneWidget);
    expect(find.byType(CaseCardSkeleton), findsNWidgets(2));
    pending.complete(Result.success(hubData()));
  });

  testWidgets('план есть — сводка, план, документы, «Ситуация изменилась»', (
    tester,
  ) async {
    whenData(hubData());

    await harness.pumpHub(tester);

    expect(find.text('Пристав бездействует'), findsOneWidget);
    expect(find.text('план от 18 сентября'), findsOneWidget);
    expect(find.text('Иванов Павел Андреевич'), findsOneWidget);
    expect(find.text('320 000 ₽'), findsOneWidget);
    expect(find.text('ИП возбуждено'), findsOneWidget);
    expect(find.text('ТЕКУЩИЙ ПЛАН'), findsOneWidget);
    expect(find.text('ДОКУМЕНТЫ · 9'), findsOneWidget);
    expect(find.text('Ситуация изменилась'), findsOneWidget);

    await tapText(tester, 'Открыть план');
    await tapText(tester, 'Все документы');
    await tapText(tester, 'Ситуация изменилась');

    expect(harness.hubRouter.calls, [
      'plan:case-1:turn-1',
      'plan:case-1:turn-1',
      'situation:case-1:active',
    ]);
  });

  testWidgets('«ИСТОРИЯ» под фактами — «Вся история» ведёт на S10 (AG-0033)', (
    tester,
  ) async {
    whenData(hubData());
    await harness.pumpHub(tester);

    await tapText(tester, 'Вся история');

    expect(find.text('ИСТОРИЯ'), findsOneWidget);
    expect(harness.hubRouter.calls, ['history:Пристав бездействует']);
  });

  testWidgets('завершённое — «Вся история» четвёртой строкой (AG-0033)', (
    tester,
  ) async {
    whenData(hubData(archivedAt: DateTime(2026, 8, 12)));
    await harness.pumpHub(tester);

    await tapText(tester, 'Вся история');

    expect(harness.hubRouter.calls, ['history:Пристав бездействует']);
  });

  testWidgets('черновик — «Плана пока нет», «Описать ситуацию»', (
    tester,
  ) async {
    whenData(hubData(kind: CaseHubKind.draft, facts: const Facts()));

    await harness.pumpHub(tester);

    expect(find.text('Плана пока нет'), findsOneWidget);
    expect(find.text('ТЕКУЩИЙ ПЛАН'), findsNothing);
    expect(find.text('Описать ситуацию'), findsOneWidget);
    // Чужой черновик — «Заполнить» нет.
    expect(find.text('ЗАПОЛНИТЬ'), findsNothing);
    expect(find.text('Не заполнено'), findsNWidgets(5));
  });

  testWidgets('черновик из анкеты на устройстве — «Заполнить» ведёт в анкету', (
    tester,
  ) async {
    whenData(
      hubData(
        kind: CaseHubKind.draft,
        facts: const Facts(),
        canFillIntake: true,
      ),
    );

    await harness.pumpHub(tester);
    await tapText(tester, 'ЗАПОЛНИТЬ');

    expect(harness.hubRouter.calls, ['intake']);
  });

  testWidgets('план устарел — плашка, прежний план, «Обновить план»', (
    tester,
  ) async {
    whenData(hubData(kind: CaseHubKind.stale));

    await harness.pumpHub(tester);

    expect(find.textContaining('Факты изменились 18 сентября'), findsOneWidget);
    expect(find.text('Открыть прежний план'), findsOneWidget);
    expect(find.text('Обновить план'), findsOneWidget);
  });

  testWidgets('stop — «Что делать дальше» ведёт на S8 стопа', (tester) async {
    whenData(hubData(kind: CaseHubKind.stop, stopTurnId: 'stop'));

    await harness.pumpHub(tester);

    expect(find.text('Разбор остановлен'), findsWidgets);
    await tapText(tester, 'Что делать дальше');

    expect(harness.hubRouter.calls, ['plan:case-1:stop']);
  });

  testWidgets('идёт разбор — «Смотреть разбор» ведёт на S6', (tester) async {
    whenData(hubData(kind: CaseHubKind.draft, activeTurnId: 'turn-busy'));

    await harness.pumpHub(tester);

    expect(find.text('Идёт разбор'), findsOneWidget);
    expect(find.text('Описать ситуацию'), findsNothing);
    await tapText(tester, 'Смотреть разбор');

    expect(harness.hubRouter.calls, ['turn:case-1:turn-busy']);
  });

  group('«Факты дела» сворачиваются (AG-0051, D85)', () {
    testWidgets('план есть — свёрнуты, «Открыть план» в первом экране', (
      tester,
    ) async {
      whenData(hubData());

      await harness.pumpHub(tester, size: const Size(402, 874));

      expect(find.text('ФАКТЫ ДЕЛА'), findsOneWidget);
      expect(find.text('Производство и долг'), findsNothing);
      expect(find.text('Открыть план').hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<CollapsibleSectionHeader>(
              find.byType(CollapsibleSectionHeader),
            )
            .isExpanded,
        isFalse,
      );
    });

    testWidgets('план устарел — тоже свёрнуты', (tester) async {
      whenData(hubData(kind: CaseHubKind.stale));

      await harness.pumpHub(tester);

      expect(find.text('ФАКТЫ ДЕЛА'), findsOneWidget);
      expect(find.text('Производство и долг'), findsNothing);
    });

    testWidgets('тап по заголовку — раскрыты, повторный — свёрнуты', (
      tester,
    ) async {
      whenData(hubData());
      await harness.pumpHub(tester);

      await tapText(tester, 'ФАКТЫ ДЕЛА');

      expect(find.text('Производство и долг'), findsOneWidget);
      expect(find.byIcon(AlgIcons.expandLess), findsOneWidget);

      await tapText(tester, 'ФАКТЫ ДЕЛА');

      expect(find.text('Производство и долг'), findsNothing);
    });

    Future<void> expectExpanded(WidgetTester tester, CaseHubData data) async {
      whenData(data);

      await harness.pumpHub(tester);

      expect(find.text('ФАКТЫ ДЕЛА'), findsOneWidget);
      expect(find.text('Производство и долг'), findsOneWidget);
      expect(
        tester
            .widget<CollapsibleSectionHeader>(
              find.byType(CollapsibleSectionHeader),
            )
            .isExpanded,
        isTrue,
      );
    }

    testWidgets('плана нет, черновик — раскрыты', (tester) async {
      await expectExpanded(
        tester,
        hubData(kind: CaseHubKind.draft, facts: const Facts()),
      );
    });

    testWidgets('плана нет, идёт разбор — раскрыты', (tester) async {
      await expectExpanded(
        tester,
        hubData(kind: CaseHubKind.draft, activeTurnId: 'turn-busy'),
      );
      expect(find.text('Идёт разбор'), findsOneWidget);
    });

    testWidgets('плана нет, stop — раскрыты', (tester) async {
      await expectExpanded(
        tester,
        hubData(kind: CaseHubKind.stop, stopTurnId: 'stop'),
      );
      expect(find.text('Разбор остановлен'), findsWidgets);
    });
  });

  testWidgets('факт раскрывается — строки «ключ — значение»', (tester) async {
    whenData(hubData());

    await harness.pumpHub(tester);
    await tapText(tester, 'ФАКТЫ ДЕЛА');
    await tapText(tester, 'Производство и долг');

    expect(find.byType(FactExpanded), findsOneWidget);
    expect(find.text('Номер ИП'), findsOneWidget);
    expect(find.text('Тверской ОСП'), findsWidgets);
  });

  testWidgets('«Не возбуждено»: «Подача листа» в фактах, подач нет (D73)', (
    tester,
  ) async {
    whenData(
      hubData(
        facts: Facts(
          debtor: hubFacts.debtor,
          enforcement: Enforcement(
            status: EnforcementStatus.notOpened,
            writSent: true,
            writChannel: SubmissionChannel.inPerson,
            writReceivedAt: DateTime(2026, 10, 2),
          ),
        ),
      ),
    );

    await harness.pumpHub(tester);
    await tapText(tester, 'ФАКТЫ ДЕЛА');
    expect(find.text('Прошлые подачи'), findsNothing);
    await tapText(tester, 'Производство и долг');

    expect(find.text('Лист направлен в ОСП'), findsOneWidget);
    expect(find.text('Лично через канцелярию (под штамп)'), findsOneWidget);
    expect(find.text('Получен ОСП'), findsOneWidget);
    expect(find.text('02.10.2026'), findsOneWidget);
  });

  testWidgets('«Окончено»: вопросы окончания, S5 без чипс (D73)', (
    tester,
  ) async {
    whenData(
      hubData(
        facts: Facts(
          debtor: hubFacts.debtor,
          enforcement: const Enforcement(
            status: EnforcementStatus.closed,
            closedReason: ClosedReason.impossible,
            writLost: WritLost.no,
            closingOrderOnHand: YesNoUnknown.unknown,
          ),
        ),
      ),
    );

    await harness.pumpHub(tester);
    await tapText(tester, 'ФАКТЫ ДЕЛА');
    await tapText(tester, 'Производство и долг');

    expect(find.text('Основание окончания'), findsOneWidget);
    expect(
      find.text('Невозможность взыскания (нет имущества)'),
      findsOneWidget,
    );
    expect(find.text('Терялся ли лист'), findsOneWidget);
    expect(find.text('Постановление об окончании'), findsOneWidget);

    await tapText(tester, 'Ситуация изменилась');

    expect(harness.hubRouter.calls.last, 'situation:case-1:closed');
  });

  testWidgets('дело не найдено — «К списку дел»', (tester) async {
    when(() => harness.loadHub(any()))
        .thenAnswer((_) async => Result.failure(const CaseNotFoundFailure()));

    await harness.pumpHub(tester);
    await tapText(tester, 'К списку дел');

    expect(harness.hubRouter.calls, ['cases']);
  });

  testWidgets('нет сети — «Повторить» перезапрашивает', (tester) async {
    when(() => harness.loadHub(any()))
        .thenAnswer((_) async => Result.failure(const NoConnectionFailure()));

    await harness.pumpHub(tester);
    expect(find.text('Нет связи'), findsOneWidget);

    whenData(hubData());
    await tapText(tester, 'Повторить');

    expect(find.text('ТЕКУЩИЙ ПЛАН'), findsOneWidget);
  });

  testWidgets('нет сети, дело в кэше списка — шапка из кэша (Д-104)', (
    tester,
  ) async {
    when(() => harness.loadHub(any())).thenAnswer(
      (_) async => Result.failure(
        CaseHubOfflineFailure(cached: summary('case-1', digest: digest())),
      ),
    );

    await harness.pumpHub(tester);

    expect(find.text('Дело case-1'), findsOneWidget);
    expect(find.text('Иванов П. А.'), findsOneWidget);
    expect(find.text('Нет связи'), findsOneWidget);
    expect(
      find.text('Дело откроется, когда интернет вернётся.'),
      findsOneWidget,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/s3_offline.png'),
    );
  });

  testWidgets('«назад» — на S2', (tester) async {
    whenData(hubData());

    await harness.pumpHub(tester);
    await tester.tap(find.byIcon(AlgIcons.arrowBack));
    await tester.pumpAndSettle();

    expect(harness.hubRouter.calls, ['back']);
  });
}
