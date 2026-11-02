import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/field_value.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/failures/intake_failure.dart';
import 'package:intake/presentation/parties/parties_form.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/intake_harness.dart';

void main() {
  late IntakeHarness harness;

  setUp(() async => harness = await IntakeHarness.setUp());
  tearDown(() => harness.dispose());

  Finder fieldWithLabel(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(AppTextField));

  Future<void> tapNext(WidgetTester tester) async {
    await tester.tap(find.text('Дальше'));
    await tester.pumpAndSettle();
  }

  testWidgets('каркас: шапка, шаг 2 из 7, группы и «Дальше»', (tester) async {
    await harness.pumpParties(tester);

    expect(find.text('Стороны'), findsOneWidget);
    expect(find.text('Анкета · шаг 2 из 7'), findsOneWidget);
    expect(
      tester.widget<StepProgress>(find.byType(StepProgress)).value,
      IntakeRoute.full.progress(IntakeStep.parties),
    );
    expect(find.text('ВЗЫСКАТЕЛЬ — ВЫ'), findsOneWidget);
    expect(find.text('ДОЛЖНИК'), findsOneWidget);
    expect(find.text('Дальше'), findsOneWidget);
  });

  testWidgets('пустой шаг по «Дальше» — тексты ошибок SPEC §5 дословно', (
    tester,
  ) async {
    await harness.pumpParties(tester);

    await tapNext(tester);

    expect(find.text('Без ФИО документ не примут'), findsNWidgets(2));
    expect(find.text('Сюда придёт ответ пристава'), findsOneWidget);
    expect(find.text('Нужен для шапки заявления'), findsOneWidget);
    expect(harness.stepOf(tester), IntakeStep.parties);
  });

  testWidgets('правка поля снимает его ошибку', (tester) async {
    await harness.pumpParties(tester);
    await tapNext(tester);

    await tester.enterText(find.byType(EditableText).first, 'Иванова');
    await tester.pump();

    expect(find.text('Без ФИО документ не примут'), findsOneWidget);
  });

  testWidgets('несуществующая и будущая дата рождения', (tester) async {
    await harness.pumpParties(tester);
    final date = find.descendant(
      of: find.byType(DateField),
      matching: find.byType(EditableText),
    );

    await tester.enterText(date, '31022024');
    await tapNext(tester);
    expect(find.text('Проверьте дату: такой нет'), findsOneWidget);

    await tester.enterText(date, '01012030');
    await tapNext(tester);
    expect(find.text('Дата не может быть позже сегодняшней'), findsOneWidget);
  });

  testWidgets('«Не знаю» у даты рождения: поле приглушено, «Ввести» вернёт', (
    tester,
  ) async {
    await harness.pumpParties(tester);
    await tester.ensureVisible(find.byType(DateField));

    await tester.tap(find.text('Не знаю').first);
    await tester.pump();

    expect(find.byType(DateField), findsNothing);
    expect(find.text('Ввести'), findsOneWidget);

    await tester.tap(find.text('Ввести'));
    await tester.pump();

    expect(find.byType(DateField), findsOneWidget);
  });

  testWidgets('тач-зона «Не знаю» и «Ввести» — не меньше 48', (tester) async {
    await harness.pumpParties(tester);

    for (final link in tester.widgetList<TextLink>(find.byType(TextLink))) {
      final size = tester.getSize(find.byWidget(link));
      expect(size.height, greaterThanOrEqualTo(AlgShapes.minTouch));
      expect(size.width, greaterThanOrEqualTo(AlgShapes.minTouch));
    }
    expect(find.byType(TextLink), findsNWidgets(2));
  });

  testWidgets('черновик на входе: поля заполнены, «Не знаю» проставлено', (
    tester,
  ) async {
    await harness.pumpParties(
      tester,
      draft: IntakeDraft(
        parties: PartiesDraft(
          creditorFullName: 'Иванова Мария Сергеевна',
          debtorBirthDate: FieldFilled(DateTime(1988, 4, 2)),
          debtorAddressActual: const FieldUnknown(),
        ),
      ),
    );

    expect(find.text('Иванова Мария Сергеевна'), findsOneWidget);
    expect(find.text('02.04.1988'), findsOneWidget);
    expect(find.text('Ввести'), findsOneWidget);
  });

  testWidgets('проверено — сохранение и переход дальше', (tester) async {
    await harness.pumpParties(
      tester,
      draft: const IntakeDraft(
        parties: PartiesDraft(
          creditorFullName: 'Иванова Мария Сергеевна',
          creditorAddress: 'Москва, ул. Тверская, д. 12',
          debtorFullName: 'Иванов Павел Андреевич',
          debtorAddressRegistration: 'Москва, ул. Ленина, д. 1',
        ),
      ),
    );

    await tapNext(tester);

    expect(harness.stepOf(tester), IntakeStep.children);
    expect(
      harness.session.draft.parties.debtorFullName,
      'Иванов Павел Андреевич',
    );
  });

  testWidgets('черновик не записался — тост SPEC §5, экран остаётся', (
    tester,
  ) async {
    when(() => harness.mocks.saveStep(any())).thenAnswer(
      (_) async => const Result<AppFailure, void>.failure(
        IntakeDraftNotSavedFailure(cause: 'keychain'),
      ),
    );
    await harness.pumpParties(
      tester,
      draft: const IntakeDraft(
        parties: PartiesDraft(
          creditorFullName: 'Иванова Мария Сергеевна',
          creditorAddress: 'Москва',
          debtorFullName: 'Иванов Павел Андреевич',
          debtorAddressRegistration: 'Москва',
        ),
      ),
    );

    await tester.tap(find.text('Дальше'));
    await tester.pump();

    expect(
      find.text('Не удалось сохранить черновик. Проверьте подключение'),
      findsOneWidget,
    );
    expect(harness.stepOf(tester), IntakeStep.parties);
    // Тост уходит сам — дожидаемся, чтобы не оставить таймер.
    await tester.pump(Toast.displayDuration);
    await tester.pumpAndSettle();
  });

  testWidgets('«назад» в шапке с S4.1 — шаг статуса, не выход (D73)', (
    tester,
  ) async {
    await harness.pumpParties(tester);

    await tester.tap(find.byType(IconCircleButton));
    await tester.pumpAndSettle();

    expect(harness.router.closeCalls, 0);
    expect(harness.stepOf(tester), IntakeStep.status);
  });

  testWidgets('введённое остаётся в сессии анкеты — не в черновике', (
    tester,
  ) async {
    await harness.pumpParties(tester);

    await tester.enterText(
      find.descendant(
        of: fieldWithLabel('Телефон'),
        matching: find.byType(EditableText),
      ),
      '+7 916 000-00-00',
    );
    await tester.pump();

    expect(
      harness.session.formOf<PartiesForm>()?.creditorPhone,
      '+7 916 000-00-00',
    );
    expect(harness.session.draft.parties, const PartiesDraft());
  });
}
