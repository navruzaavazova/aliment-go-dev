import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  TextEditingValue edit(String text, {int? cursor}) => TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: cursor ?? text.length),
  );

  // Контроллер у полей свой, внутренний — текст читаем с `EditableText`.
  String textOf(WidgetTester tester) =>
      tester.widget<EditableText>(find.byType(EditableText)).controller.text;

  group('DateMaskFormatter', () {
    const formatter = DateMaskFormatter();

    TextEditingValue format(String text, {int? cursor}) => formatter
        .formatEditUpdate(TextEditingValue.empty, edit(text, cursor: cursor));

    test('точки встают перед третьей и пятой цифрой', () {
      expect(format('1').text, '1');
      expect(format('12').text, '12');
      expect(format('123').text, '12.3');
      expect(format('12032').text, '12.03.2');
      expect(format('12032024').text, '12.03.2024');
    });

    test('стёртая точка не возвращается: «12.» → «12»', () {
      expect(format('12.').text, '12');
    });

    test('нецифры выбрасываются, лишние цифры отрезаются с конца', () {
      expect(format('1a2/03-2024').text, '12.03.2024');
      expect(format('120320241030').text, '12.03.2024');
    });

    test('курсор остаётся после той же цифры', () {
      // Вставили «5» после второй цифры в «12.03.2024»: «125.03.2024».
      final result = format('125.03.2024', cursor: 3);

      expect(result.text, '12.50.3202');
      expect(result.selection.baseOffset, 4);
    });
  });

  group('AmountGroupingFormatter', () {
    const formatter = AmountGroupingFormatter();

    TextEditingValue format(String text, {int? cursor, String previous = ''}) =>
        formatter.formatEditUpdate(edit(previous), edit(text, cursor: cursor));

    test('разряды через пробел', () {
      expect(format('320000').text, '320 000');
      expect(format('1500000').text, '1 500 000');
      expect(format('999').text, '999');
    });

    test('вставка с нецифрами остаётся как есть — её поймает проверка', () {
      expect(format('15 000,50').text, '15 000,50');
      expect(format('15к').text, '15к');
    });

    test('больше 12 цифр не набирается', () {
      expect(
        format('1234567890123', previous: '123 456 789 012').text,
        '123 456 789 012',
      );
    });

    test('курсор остаётся после той же цифры', () {
      // «15 000», дописали «1» после первой цифры: «115 000».
      final result = format('115 000', cursor: 2);

      expect(result.text, '115 000');
      expect(result.selection.baseOffset, 2);
    });
  });

  group('DateField', () {
    testWidgets('маска с клавиатуры, клавиатура цифровая, подсказка формата', (
      tester,
    ) async {
      final entered = <String>[];

      await pumpKit(tester, DateField(label: 'Дата', onChanged: entered.add));
      expect(find.text('дд.мм.гггг'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '04092026');

      expect(textOf(tester), '04.09.2026');
      expect(entered.last, '04.09.2026');
      expect(
        tester.widget<TextField>(find.byType(TextField)).keyboardType,
        TextInputType.number,
      );
    });

    testWidgets('вставка даты с точками сохраняет формат', (tester) async {
      await pumpKit(tester, const DateField(label: 'Дата'));
      await tester.enterText(find.byType(TextField), '31.02.2024');

      expect(textOf(tester), '31.02.2024');
    });

    testWidgets('ошибка видна под полем', (tester) async {
      await pumpKit(
        tester,
        const DateField(label: 'Дата', errorText: 'Проверьте дату: такой нет'),
      );

      expect(find.text('Проверьте дату: такой нет'), findsOneWidget);
    });
  });

  group('AmountField', () {
    testWidgets('группирует разряды на вводе', (tester) async {
      await pumpKit(tester, const AmountField(label: 'Сумма, ₽'));
      await tester.enterText(find.byType(TextField), '320000');

      expect(textOf(tester), '320 000');
    });

    testWidgets('вставку с копейками не обрезает', (tester) async {
      await pumpKit(tester, const AmountField(label: 'Сумма, ₽'));
      await tester.enterText(find.byType(TextField), '15 000,50');

      expect(textOf(tester), '15 000,50');
    });
  });

  group('PickerField', () {
    testWidgets('пустое — подсказка; нажимается всё поле', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        PickerField(
          label: 'Отдел судебных приставов · из справочника',
          icon: AlgIcons.location,
          hint: 'Выберите отдел',
          onTap: () => taps++,
        ),
      );

      expect(find.text('Выберите отдел'), findsOneWidget);
      await tester.tap(find.byIcon(AlgIcons.expandMore));
      await tester.tap(find.text('Выберите отдел'));

      expect(taps, 2);
    });

    testWidgets('выбранное — две строки, коробка не ниже поля ввода', (
      tester,
    ) async {
      await pumpKit(
        tester,
        PickerField(
          icon: AlgIcons.location,
          hint: 'Выберите отдел',
          value: 'Тверской ОСП',
          caption: '77 · Москва',
          onTap: () {},
        ),
      );

      expect(find.text('Выберите отдел'), findsNothing);
      expect(find.text('Тверской ОСП'), findsOneWidget);
      expect(find.text('77 · Москва'), findsOneWidget);
      expect(
        tester
            .getSize(
              find.descendant(
                of: find.byType(PickerField),
                matching: find.byType(GestureDetector),
              ),
            )
            .height,
        greaterThanOrEqualTo(AppTextField.defaultHeight),
      );
    });
  });

  group('PickerField · сброс', () {
    Widget picker({
      String? value,
      VoidCallback? onTap,
      VoidCallback? onClear,
    }) => PickerField(
      icon: AlgIcons.map,
      hint: 'Выберите регион',
      value: value,
      caption: value == null ? null : '77',
      onTap: onTap ?? () {},
      onClear: onClear ?? () {},
      clearLabel: 'Сбросить регион',
    );

    testWidgets('выбрано — крестик вместо стрелки, сброс отдельно от выбора', (
      tester,
    ) async {
      var taps = 0;
      var clears = 0;

      await pumpKit(
        tester,
        picker(value: 'Москва', onTap: () => taps++, onClear: () => clears++),
      );

      expect(find.byIcon(AlgIcons.expandMore), findsNothing);
      await tester.tap(find.byIcon(AlgIcons.close));
      await tester.tap(find.text('Москва'));

      expect(clears, 1);
      expect(taps, 1);
      expect(
        tester.getSize(find.byType(IconAction)),
        const Size.square(AlgShapes.minTouch),
      );
    });

    testWidgets('ничего не выбрано — стрелка, крестика нет', (tester) async {
      await pumpKit(tester, picker());

      expect(find.byIcon(AlgIcons.close), findsNothing);
      expect(find.byIcon(AlgIcons.expandMore), findsOneWidget);
    });

    testWidgets('крестик виден скринридеру отдельной кнопкой', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpKit(tester, picker(value: 'Москва'));

      expect(find.bySemanticsLabel('Сбросить регион'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('DateField · hint', () {
    testWidgets('своя подсказка вместо формата', (tester) async {
      await pumpKit(
        tester,
        const DateField(label: 'По', hint: 'Сегодня', enabled: false),
      );

      expect(find.text('Сегодня'), findsOneWidget);
    });
  });

  group('FollowUpBlock', () {
    testWidgets('borderColor заменяет обводку', (tester) async {
      await pumpKit(
        tester,
        FollowUpBlock(
          title: 'Есть ли имущество на супругу?',
          borderColor: AlgColors.light.hairline,
          child: const SizedBox(height: 10),
        ),
      );

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(FollowUpBlock),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.border, Border.all(color: AlgColors.light.hairline));
    });

    testWidgets('вопрос со стрелкой и ответ под ним', (tester) async {
      await pumpKit(
        tester,
        const FollowUpBlock(
          title: 'Запрашивали помесячный расчёт?',
          child: Text('ответ'),
        ),
      );

      expect(find.byIcon(AlgIcons.subdirectoryArrowRight), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('ответ')).dy,
        greaterThan(
          tester.getBottomLeft(find.text('Запрашивали помесячный расчёт?')).dy,
        ),
      );
    });
  });

  group('PickerField · скринридер', () {
    testWidgets('кнопка с подписью из строк поля и нажатием', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpKit(
        tester,
        PickerField(
          label: 'ОСП',
          icon: AlgIcons.location,
          hint: 'Выберите отдел',
          onTap: () {},
        ),
      );

      expect(
        tester.getSemantics(
          find.descendant(
            of: find.byType(PickerField),
            matching: find.byType(GestureDetector),
          ),
        ),
        matchesSemantics(
          label: 'ОСП, Выберите отдел',
          isButton: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  group('UnknownAnswerField', () {
    Widget unknownField({
      required bool isUnknown,
      VoidCallback? onUnknownTap,
      VoidCallback? onEnterTap,
      String? errorText,
    }) => UnknownAnswerField(
      label: 'Начальник ОСП',
      isUnknown: isUnknown,
      onUnknownTap: onUnknownTap ?? () {},
      onEnterTap: onEnterTap ?? () {},
      field: AppTextField(
        hint: 'ФИО',
        state: errorText == null ? FieldState.normal : FieldState.error,
        errorText: errorText,
      ),
    );

    testWidgets('обычное состояние: поле и ссылка «Не знаю»', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        unknownField(isUnknown: false, onUnknownTap: () => taps++),
      );

      expect(find.text('ФИО'), findsOneWidget);
      await tester.tap(find.text('Не знаю'));

      expect(taps, 1);
    });

    testWidgets('«Не знаю» проставлено: приглушённое значение и «Ввести»', (
      tester,
    ) async {
      var taps = 0;

      await pumpKit(
        tester,
        unknownField(isUnknown: true, onEnterTap: () => taps++),
      );

      expect(find.text('ФИО'), findsNothing);
      expect(find.text('Не знаю'), findsOneWidget);
      await tester.tap(find.text('Ввести'));
      // Нажатие на само поле тоже возвращает ввод. По координате: текст
      // лежит под `IgnorePointer`, нажатие ловит обёртка поля.
      await tester.tapAt(tester.getCenter(find.text('Не знаю')));

      expect(taps, 2);
    });

    testWidgets('тач-зона ссылки не меньше 48 в обоих состояниях', (
      tester,
    ) async {
      for (final isUnknown in <bool>[false, true]) {
        await pumpKit(tester, unknownField(isUnknown: isUnknown));

        final link = tester.getSize(find.byType(TextLink));
        expect(link.height, greaterThanOrEqualTo(AlgShapes.minTouch));
        expect(link.width, greaterThanOrEqualTo(AlgShapes.minTouch));
      }
    });

    testWidgets('ссылка по центру коробки поля, ошибка её не сдвигает', (
      tester,
    ) async {
      for (final errorText in <String?>[null, 'Строка ошибки под полем']) {
        await pumpKit(
          tester,
          unknownField(isUnknown: false, errorText: errorText),
        );

        expect(
          tester.getCenter(find.byType(TextLink)).dy,
          closeTo(tester.getCenter(find.byType(TextField)).dy, 1),
          reason: '$errorText',
        );
      }
    });
  });
}
