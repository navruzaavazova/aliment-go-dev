import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:intake/presentation/writ/writ_form.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  final requisites = IntakeDraft(
    writ: WritDraft(
      issuedBy: 'Тверской районный суд г. Москвы',
      issuedAt: DateTime(2024, 3, 12),
    ),
  );

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
  }

  Future<void> selectKind(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('первый вход: шаг 4 из 7, лист выбран, вид назначения нет', (
    tester,
  ) async {
    await harness.pumpWrit(tester);

    expect(find.text('Анкета · шаг 4 из 7'), findsOneWidget);
    expect(
      tester.widget<SegmentedTabs>(find.byType(SegmentedTabs)).selectedIndex,
      0,
    );
    expect(
      tester
          .widgetList<SheetOptionRow>(find.byType(SheetOptionRow))
          .where((row) => row.selected),
      isEmpty,
    );
    expect(find.byType(FilterPill), findsNothing);
    expect(find.byType(AmountField), findsNothing);
  });

  testWidgets('пустой шаг по «Дальше» — тексты ошибок', (tester) async {
    await harness.pumpWrit(tester);

    await tapNext(tester);

    expect(find.text('Нужен для шапки заявления'), findsOneWidget);
    expect(find.text('Нужна для шапки заявления'), findsOneWidget);
    expect(
      find.text(
        'Выберите долю или укажите сумму — без этого не посчитать долг',
      ),
      findsOneWidget,
    );
  });

  testWidgets('состав полей по виду назначения', (tester) async {
    await harness.pumpWrit(tester, draft: requisites);

    await selectKind(tester, 'В долях от дохода');
    expect(find.byType(FilterPill), findsNWidgets(4));
    expect(find.byType(AmountField), findsNothing);

    await selectKind(tester, 'В твёрдой сумме');
    expect(find.byType(FilterPill), findsNothing);
    expect(find.text('Сумма в месяц, ₽'), findsOneWidget);
    expect(find.text('Дата начала взыскания · необязательно'), findsOneWidget);

    await selectKind(tester, 'Смешанно: доли и твёрдая сумма');
    expect(find.byType(FilterPill), findsNWidgets(4));
    expect(find.text('Сумма в месяц, ₽'), findsOneWidget);
    expect(find.text('Дата начала взыскания · необязательно'), findsNothing);
  });

  testWidgets('смена вида стирает сумму и в поле', (tester) async {
    await harness.pumpWrit(tester, draft: requisites);
    await selectKind(tester, 'В твёрдой сумме');
    await tester.enterText(
      find.descendant(
        of: find.byType(AmountField),
        matching: find.byType(EditableText),
      ),
      '15000',
    );
    await tester.pump();

    await selectKind(tester, 'В долях от дохода');
    await selectKind(tester, 'В твёрдой сумме');

    expect(find.text('15 000'), findsNothing);
    expect(harness.session.formOf<WritForm>()?.fixedAmount, isEmpty);
  });

  testWidgets('сумма с копейками — «Только цифры, без копеек»', (tester) async {
    await harness.pumpWrit(tester, draft: requisites);
    await selectKind(tester, 'В твёрдой сумме');
    await tester.enterText(
      find.descendant(
        of: find.byType(AmountField),
        matching: find.byType(EditableText),
      ),
      '15 000,50',
    );

    await tapNext(tester);

    expect(find.text('Только цифры, без копеек'), findsOneWidget);
  });

  testWidgets('доля выбрана — сохранение и переход дальше', (tester) async {
    await harness.pumpWrit(tester, draft: requisites);
    await selectKind(tester, 'В долях от дохода');
    await tester.tap(find.text('1/4'));
    await tester.pump();

    await tapNext(tester);

    expect(harness.stepOf(tester), IntakeStep.enforcement);
    expect(harness.session.draft.writ.share, '1/4');
    expect(harness.session.draft.writ.alimonyKind, AlimonyKind.share);
  });

  testWidgets('вкладка «Судебный приказ»', (tester) async {
    await harness.pumpWrit(tester);

    await tester.tap(find.text('Судебный приказ'));
    await tester.pump();

    expect(harness.session.formOf<WritForm>()?.type, WritType.courtOrder);
  });
}
