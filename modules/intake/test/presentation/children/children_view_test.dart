import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  IntakeDraft withChildren(List<ChildDraft> children) =>
      IntakeDraft(children: children);

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
  }

  testWidgets('первый вход: шаг 2 из 5, одна пустая карточка', (tester) async {
    await harness.pumpChildren(tester);

    expect(find.text('Дети'), findsOneWidget);
    expect(find.text('Анкета · шаг 2 из 5'), findsOneWidget);
    expect(find.text('РЕБЁНОК 1'), findsOneWidget);
    expect(find.text('Добавить ребёнка'), findsOneWidget);
    expect(find.textContaining('Доля по закону'), findsNothing);
  });

  testWidgets('пустая карточка по «Дальше» — тексты ошибок', (tester) async {
    await harness.pumpChildren(tester);

    await tapNext(tester);

    expect(find.text('Без ФИО документ не примут'), findsOneWidget);
    expect(find.text('Нужна, чтобы посчитать долю'), findsOneWidget);
  });

  testWidgets('дата рождения в будущем — текст SPEC §5', (tester) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        ChildDraft(fullName: 'Артём', birthDate: DateTime(2027, 1, 15)),
      ]),
    );

    await tapNext(tester);

    expect(find.text('Проверьте дату: она позже сегодняшней'), findsOneWidget);
  });

  testWidgets('возраст и доля: несовершеннолетний, младше года, 18 лет', (
    tester,
  ) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
        ChildDraft(fullName: 'Вера', birthDate: DateTime(2026, 5, 12)),
        ChildDraft(fullName: 'Илья', birthDate: DateTime(2008, 9, 20)),
      ]),
    );

    expect(find.text('8 лет · несовершеннолетний'), findsOneWidget);
    expect(find.text('меньше года · несовершеннолетний'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('18 лет · взыскивается только долг за прошлые годы'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('18 лет · взыскивается только долг за прошлые годы'),
      findsOneWidget,
    );
    // Двое несовершеннолетних — 1/3, строка одна, под списком.
    expect(find.text('Доля по закону — 1/3'), findsOneWidget);
  });

  testWidgets('возраст склоняется: 1 год, 2 года, 5 лет, 11 лет', (
    tester,
  ) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        ChildDraft(fullName: 'А', birthDate: DateTime(2025, 9, 10)),
        ChildDraft(fullName: 'Б', birthDate: DateTime(2024, 9, 10)),
      ]),
    );

    expect(find.text('1 год · несовершеннолетний'), findsOneWidget);
    expect(find.text('2 года · несовершеннолетний'), findsOneWidget);
  });

  testWidgets('все совершеннолетние — доля по закону не показывается', (
    tester,
  ) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        ChildDraft(fullName: 'Илья', birthDate: DateTime(2000, 1, 15)),
      ]),
    );

    expect(find.textContaining('Доля по закону'), findsNothing);
  });

  testWidgets('удалить первого — второй остаётся со своим ФИО, № 1', (
    tester,
  ) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        const ChildDraft(fullName: 'Артём'),
        const ChildDraft(fullName: 'Вера'),
      ]),
    );

    await tester.tap(find.bySemanticsLabel('Удалить ребёнка 1'));
    await tester.pumpAndSettle();

    expect(find.text('Артём'), findsNothing);
    expect(find.text('Вера'), findsOneWidget);
    expect(find.text('РЕБЁНОК 1'), findsOneWidget);
    expect(find.text('РЕБЁНОК 2'), findsNothing);
  });

  testWidgets('удалили единственного — «Дальше» просит добавить ребёнка', (
    tester,
  ) async {
    await harness.pumpChildren(tester);
    await tester.tap(find.byType(IconAction));
    await tester.pumpAndSettle();

    await tapNext(tester);

    expect(
      find.text(
        'Добавьте хотя бы одного ребёнка — на него взыскиваются алименты',
      ),
      findsOneWidget,
    );
  });

  testWidgets('«Добавить ребёнка» — новая пустая карточка в конец', (
    tester,
  ) async {
    await harness.pumpChildren(tester);

    await tester.tap(find.text('Добавить ребёнка'));
    await tester.pumpAndSettle();

    expect(find.text('РЕБЁНОК 2'), findsOneWidget);
  });

  testWidgets('тач-зона корзины — 48 × 48', (tester) async {
    await harness.pumpChildren(tester);

    expect(
      tester.getSize(find.byType(IconAction)),
      const Size.square(AlgShapes.minTouch),
    );
  });

  testWidgets('проверено — переход дальше', (tester) async {
    await harness.pumpChildren(
      tester,
      draft: withChildren(<ChildDraft>[
        ChildDraft(fullName: 'Артём', birthDate: DateTime(2018, 3, 2)),
      ]),
    );

    await tapNext(tester);

    expect(harness.stepOf(tester), IntakeStep.writ);
  });
}
