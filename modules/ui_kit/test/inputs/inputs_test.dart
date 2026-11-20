import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('AppTextField', () {
    testWidgets('ввод доходит до обработчика', (tester) async {
      final entered = <String>[];

      await pumpKit(tester, AppTextField(hint: '+998', onChanged: entered.add));
      await tester.enterText(find.byType(TextField), '+998 90');

      expect(entered, <String>['+998 90']);
    });

    testWidgets('выключенное поле не принимает ввод', (tester) async {
      await pumpKit(
        tester,
        const AppTextField(hint: '+998', state: FieldState.disabled),
      );

      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    });

    testWidgets('внешний фокус и действие клавиатуры работают', (tester) async {
      final phoneFocus = FocusNode();
      final codeFocus = FocusNode();
      addTearDown(phoneFocus.dispose);
      addTearDown(codeFocus.dispose);

      await pumpKit(
        tester,
        Column(
          children: <Widget>[
            AppTextField(
              hint: '+998',
              focusNode: phoneFocus,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => codeFocus.requestFocus(),
            ),
            AppTextField(hint: 'Код', focusNode: codeFocus),
          ],
        ),
      );

      phoneFocus.requestFocus();
      await tester.pump();
      expect(phoneFocus.hasFocus, isTrue);

      // «Далее» на клавиатуре уводит фокус на следующее поле.
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      expect(codeFocus.hasFocus, isTrue);
    });

    testWidgets('маска, автофокус и подсказки автозаполнения доходят до поля', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);

      await pumpKit(
        tester,
        AppTextField(
          controller: controller,
          hint: '+998',
          autofocus: true,
          autofillHints: const <String>[AutofillHints.telephoneNumber],
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
        ),
      );

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.autofocus, isTrue);
      expect(field.autofillHints, <String>[AutofillHints.telephoneNumber]);

      await tester.enterText(find.byType(TextField), '90 12');

      expect(controller.text, '9012');
    });

    testWidgets('height задаёт высоту поля, дефолт — 56', (tester) async {
      await pumpKit(tester, const AppTextField(hint: '5 000'));

      final box = find.descendant(
        of: find.byType(AppTextField),
        matching: find.byType(SizedBox),
      );

      expect(tester.getSize(box.first).height, 56);

      await pumpKit(tester, const AppTextField(hint: '5 000', height: 52));

      expect(tester.getSize(box.first).height, 52);
    });

    testWidgets('у выключенного поля цвет подсказки ставит поле', (
      tester,
    ) async {
      await pumpKit(
        tester,
        AppTextField(
          hint: '5 000',
          state: FieldState.disabled,
          hintStyle: AlgTypography.field.copyWith(
            color: AlgColors.light.onSurfaceVariant,
          ),
        ),
      );

      expect(
        tester
            .widget<TextField>(find.byType(TextField))
            .decoration
            ?.hintStyle
            ?.color,
        AlgColors.light.onSurfaceDisabled,
      );
    });

    testWidgets('без параметров стиля поле прежнее', (tester) async {
      await pumpKit(tester, const AppTextField(hint: '+998'));

      final field = tester.widget<TextField>(find.byType(TextField));

      expect(field.style?.fontSize, 16);
      expect(
        field.decoration?.hintStyle?.color,
        AlgColors.light.onSurfaceMuted,
      );
    });

    testWidgets('подпись и текст ошибки показываются', (tester) async {
      await pumpKit(
        tester,
        const AppTextField(
          label: 'Телефон',
          hint: '+998',
          state: FieldState.error,
          errorText: 'Введите номер полностью',
        ),
      );

      expect(find.text('Телефон'), findsOneWidget);
      expect(find.text('Введите номер полностью'), findsOneWidget);
    });

    testWidgets('подсказка под полем; ошибка её заменяет', (tester) async {
      const helper = '14 цифр — есть на чеке';

      await pumpKit(
        tester,
        const AppTextField(label: 'Идентификатор', helperText: helper),
      );
      expect(find.text(helper), findsOneWidget);

      await pumpKit(
        tester,
        const AppTextField(
          label: 'Идентификатор',
          helperText: helper,
          state: FieldState.error,
          errorText: 'Нужно 14 цифр',
        ),
      );
      expect(find.text(helper), findsNothing);
      expect(find.text('Нужно 14 цифр'), findsOneWidget);
    });

    testWidgets('фокус переводит поле в focused без внешнего состояния', (
      tester,
    ) async {
      await pumpKit(tester, const AppTextField(hint: '+998'));

      await tester.tap(find.byType(TextField));
      await tester.pump();

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(AppTextField),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;

      expect(decoration.border?.top.width, 2);
      expect(decoration.boxShadow, isNotNull);
    });
  });

  group('FilterPill', () {
    testWidgets('чип фильтра нажимается на 48, а рисуется на 36', (
      tester,
    ) async {
      await pumpKit(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: FilterPill(label: 'Доставка', onTap: () {}),
        ),
      );

      final zone = tester.getSize(find.byType(FilterPill));
      final chip = tester.getSize(
        find
            .descendant(
              of: find.byType(FilterPill),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );

      expect(zone.height, AlgShapes.minTouch);
      expect(chip.height, FilterPill.filterHeight);
    });

    testWidgets('крестик снимает фильтр, тело чипа — открывает его', (
      tester,
    ) async {
      var opened = 0;
      var removed = 0;

      await pumpKit(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: FilterPill(
            label: 'Перфораторы',
            onTap: () => opened++,
            selected: true,
            removable: true,
            onRemove: () => removed++,
          ),
        ),
      );

      await tester.tap(find.text('Перфораторы'));
      expect(<int>[opened, removed], <int>[1, 0]);

      // Промах мимо крестика — не «не сработало», а другое действие,
      // поэтому его зона шире иконки.
      await tester.tap(find.byIcon(AlgIcons.close));
      expect(<int>[opened, removed], <int>[1, 1]);

      final removeZone = tester.getSize(
        find
            .ancestor(
              of: find.byIcon(AlgIcons.close),
              matching: find.byType(SizedBox),
            )
            .first,
      );

      expect(removeZone.width, greaterThanOrEqualTo(44));
    });

    testWidgets('длинное название режется, а не растягивает ряд', (
      tester,
    ) async {
      await pumpKit(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: FilterPill(
            label: 'Очень длинное название категории, которое не помещается',
            onTap: () {},
            selected: true,
            removable: true,
            onRemove: () {},
          ),
        ),
      );

      expect(
        tester.getSize(find.byType(FilterPill)).width,
        lessThanOrEqualTo(240),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('крупный шрифт не ломает чип', (tester) async {
      await pumpKit(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: FilterPill(
            label: 'Свободно сегодня',
            onTap: () {},
            selected: true,
            removable: true,
            onRemove: () {},
          ),
        ),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('OtpField', () {
    testWidgets('цифры расходятся по ячейкам, полный код завершает ввод', (
      tester,
    ) async {
      final completed = <String>[];

      await pumpKit(tester, OtpField(length: 4, onCompleted: completed.add));

      await tester.enterText(find.byType(TextField), '12');
      await tester.pump();

      expect(find.text('1'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(completed, isEmpty);

      await tester.enterText(find.byType(TextField), '1234');
      await tester.pump();

      expect(completed, <String>['1234']);
    });

    testWidgets('по умолчанию 6 ячеек — код подтверждения почты', (
      tester,
    ) async {
      await pumpKit(tester, const OtpField());

      expect(find.byType(OtpCell), findsNWidgets(OtpField.defaultLength));
      expect(OtpField.defaultLength, 6);
    });

    testWidgets('ячеек столько, сколько заказано', (tester) async {
      await pumpKit(tester, const OtpField(length: 4));

      expect(find.byType(OtpCell), findsNWidgets(4));
    });

    testWidgets('6 ячеек на 360 × 640 не вылезают за экран', (tester) async {
      await pumpKit(
        tester,
        const OtpField(),
        surfaceSize: const Size(360, 640),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getRect(find.byType(OtpField)).right,
        lessThanOrEqualTo(360),
      );
    });

    testWidgets('код, подставленный через контроллер, завершает ввод', (
      tester,
    ) async {
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      final changed = <String>[];
      final completed = <String>[];

      await pumpKit(
        tester,
        OtpField(
          length: 4,
          controller: controller,
          onChanged: changed.add,
          onCompleted: completed.add,
        ),
      );

      controller.text = '4719';
      await tester.pump();

      expect(changed, <String>['4719']);
      expect(completed, <String>['4719']);
      expect(find.text('9'), findsOneWidget);

      // Очистка снаружи тоже доходит до обработчика и до ячеек.
      controller.clear();
      await tester.pump();

      expect(changed.last, '');
      expect(find.text('9'), findsNothing);
    });

    testWidgets('полный код новой цифрой начинается заново', (tester) async {
      final completed = <String>[];

      await pumpKit(tester, OtpField(length: 4, onCompleted: completed.add));

      await tester.enterText(find.byType(TextField), '4719');
      await tester.pump();
      // Пользователь нажимает «5» поверх полного кода.
      await tester.enterText(find.byType(TextField), '47195');
      await tester.pump();

      expect(completed, <String>['4719']);
      expect(
        find.descendant(of: find.byType(OtpCell), matching: find.text('5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(OtpCell), matching: find.text('4')),
        findsNothing,
      );
    });

    testWidgets('вставка длинной строки режется по длине кода', (tester) async {
      final completed = <String>[];

      await pumpKit(tester, OtpField(length: 4, onCompleted: completed.add));

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();

      expect(completed, <String>['1234']);
    });

    testWidgets('readOnly и autofocus доходят до поля', (tester) async {
      await pumpKit(tester, const OtpField(readOnly: true, autofocus: true));

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.readOnly, isTrue);
      expect(field.autofocus, isTrue);
    });

    testWidgets('скринридер видит одно поле с подписью, а не ячейки', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpKit(tester, const OtpField());
      await tester.enterText(find.byType(TextField), '47');
      await tester.pump();

      // Поле прозрачное, но семантику сохраняет: подпись плюс набранное.
      expect(
        tester.getSemantics(find.byType(TextField)),
        isSemantics(label: 'Код подтверждения', value: '47', isTextField: true),
      );
      // Цифры в ячейках — картинка: отдельных узлов семантики у них нет.
      expect(find.bySemanticsLabel('4'), findsNothing);
      handle.dispose();
    });
  });

  group('FilterPill', () {
    testWidgets('нажатие и признак выбранности', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        FilterPill(
          label: 'Свободен сейчас',
          onTap: () => taps++,
          selected: true,
        ),
      );
      await tester.tap(find.byType(FilterPill));

      expect(taps, 1);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Свободен сейчас')),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets('без обработчика чип не нажимается и не зовётся кнопкой', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const FilterPill(
          label: 'Перфораторы',
          onTap: null,
          variant: ChipVariant.category,
        ),
      );
      await tester.tap(find.byType(FilterPill));

      expect(tester.takeException(), isNull);
      expect(
        tester.getSemantics(find.byType(FilterPill)),
        isSemantics(label: 'Перфораторы', isButton: false),
      );
      handle.dispose();
    });

    testWidgets('category рисует иконку справа', (tester) async {
      await pumpKit(
        tester,
        FilterPill(
          label: 'Категория',
          onTap: () {},
          variant: ChipVariant.category,
          trailingIcon: AlgIcons.chevronRight,
        ),
      );

      expect(find.byIcon(AlgIcons.chevronRight), findsOneWidget);
    });
  });

  group('OtpField — состояния', () {
    List<FieldState> cellStates(WidgetTester tester) => tester
        .widgetList<OtpCell>(find.byType(OtpCell))
        .map((cell) => cell.state)
        .toList();

    testWidgets('focused: подсвечена ячейка следующей цифры', (tester) async {
      await pumpKit(
        tester,
        OtpField(
          state: FieldState.focused,
          controller: TextEditingController(text: '48'),
        ),
      );

      expect(cellStates(tester), <FieldState>[
        FieldState.normal,
        FieldState.normal,
        FieldState.focused,
        FieldState.normal,
        FieldState.normal,
        FieldState.normal,
      ]);
    });

    testWidgets('error: красные все ячейки', (tester) async {
      await pumpKit(
        tester,
        OtpField(
          state: FieldState.error,
          controller: TextEditingController(text: '482910'),
        ),
      );

      expect(cellStates(tester), everyElement(FieldState.error));
    });
  });

  group('SegmentedTabs — выбор и тач-зона', () {
    testWidgets('выбранный сегмент помечен для скринридера', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        SegmentedTabs(
          items: const <String>['Точная', 'Примерная'],
          selectedIndex: 1,
          onChanged: (_) {},
        ),
      );

      expect(
        tester.getSemantics(find.text('Примерная')),
        isSemantics(
          label: 'Примерная',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('сегмент нажимается в зоне 48, выглядит пилюлей', (
      tester,
    ) async {
      await pumpKit(
        tester,
        SegmentedTabs(
          items: const <String>['Точная', 'Примерная'],
          selectedIndex: 0,
          onChanged: (_) {},
        ),
      );

      final zone = tester.getSize(
        find.ancestor(
          of: find.text('Точная'),
          matching: find.byType(GestureDetector),
        ),
      );
      final pill = tester.getSize(
        find
            .ancestor(
              of: find.text('Точная'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );

      expect(zone.height, greaterThanOrEqualTo(AlgShapes.minTouch));
      expect(pill.height, lessThan(AlgShapes.minTouch));
    });

    test('больше трёх сегментов — ошибка сборки', () {
      expect(
        () => SegmentedTabs(
          items: const <String>['1', '2', '3', '4'],
          selectedIndex: 0,
          onChanged: (_) {},
        ),
        throwsAssertionError,
      );
    });
  });

  group('SegmentedTabs', () {
    testWidgets('переключение отдаёт индекс', (tester) async {
      final selected = <int>[];

      await pumpKit(
        tester,
        SegmentedTabs(
          items: const <String>['Активные', 'История'],
          selectedIndex: 0,
          onChanged: selected.add,
        ),
      );
      await tester.tap(find.text('История'));

      expect(selected, <int>[1]);
    });
  });

  group('Контролы', () {
    testWidgets('чекбокс переключается и отдаёт обратное значение', (
      tester,
    ) async {
      final changes = <bool>[];

      await pumpKit(tester, AppCheckbox(value: false, onChanged: changes.add));
      await tester.tap(find.byType(AppCheckbox));

      expect(changes, <bool>[true]);
      expect(
        tester.getSize(find.byType(AppCheckbox)),
        const Size(AppCheckbox.size, AppCheckbox.size),
      );
    });

    testWidgets('чекбокс без обработчика не нажимается', (tester) async {
      await pumpKit(tester, const AppCheckbox(value: true, onChanged: null));

      expect(find.byIcon(AlgIcons.check), findsOneWidget);
    });

    testWidgets('радиокнопка сообщает о нажатии', (tester) async {
      var taps = 0;

      await pumpKit(tester, AppRadio(selected: false, onTap: () => taps++));
      await tester.tap(find.byType(AppRadio));

      expect(taps, 1);
    });

    testWidgets('прогресс шага не выходит за границы', (tester) async {
      await pumpKit(tester, const StepProgress(value: 1.4));

      expect(tester.getSemantics(find.byType(StepProgress)).value, '100%');
    });

    testWidgets('прогресс дорастает до нового значения за motion', (
      tester,
    ) async {
      await pumpKit(tester, const StepProgress(value: 0.2));
      double fill() => tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor!;

      // Первое значение — сразу, без анимации с нуля.
      expect(fill(), 0.2);

      await pumpKit(tester, const StepProgress(value: 0.4), settle: false);
      await tester.pump(StepProgress.motion ~/ 2);
      expect(fill(), inExclusiveRange(0.2, 0.4));

      await tester.pump(StepProgress.motion);
      expect(fill(), 0.4);
    });

    testWidgets('«уменьшить движение»: новое значение сразу', (tester) async {
      Widget progress(double value) => Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: StepProgress(value: value),
        ),
      );

      await pumpKit(tester, progress(0.2));
      await pumpKit(tester, progress(0.6), settle: false);

      expect(
        tester
            .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .widthFactor,
        0.6,
      );
    });
  });

  group('ChipVariant.form', () {
    testWidgets('чип формы сам держит тач-зону 48', (tester) async {
      // В ряду ленты пилл 36, а зону добирает ряд. В сетке формы добирать
      // нечем — поэтому сам чип не ниже минимальной зоны.
      await pumpKit(
        tester,
        FilterPill(
          label: 'Перфораторы',
          onTap: () {},
          variant: ChipVariant.form,
        ),
      );

      expect(
        tester.getSize(find.byType(FilterPill)).height,
        AlgShapes.minTouch,
      );
    });

    testWidgets('длинное название обрезается по maxWidth', (tester) async {
      await pumpKit(
        tester,
        FilterPill(
          label: 'Название категории, которое не помещается в один чип',
          onTap: () {},
          variant: ChipVariant.form,
          maxWidth: 200,
        ),
      );

      expect(
        tester.getSize(find.byType(FilterPill)).width,
        lessThanOrEqualTo(200),
      );
    });
  });

  group('AppTextField — пароль, почта, блокировка на время запроса', () {
    TextField fieldOf(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));

    testWidgets('пароль: точки, без автозамены и подсказок клавиатуры', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const AppTextField(label: 'Пароль', obscureText: true),
      );

      expect(fieldOf(tester).obscureText, isTrue);
      expect(fieldOf(tester).autocorrect, isFalse);
      expect(fieldOf(tester).enableSuggestions, isFalse);
    });

    testWidgets('почта: без автозамены, подсказки клавиатуры остаются', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const AppTextField(
          label: 'E-mail',
          keyboardType: TextInputType.emailAddress,
        ),
      );

      expect(fieldOf(tester).obscureText, isFalse);
      expect(fieldOf(tester).autocorrect, isFalse);
      expect(fieldOf(tester).enableSuggestions, isTrue);
    });

    testWidgets('обычное поле: автозамена и подсказки как у системы', (
      tester,
    ) async {
      await pumpKit(tester, const AppTextField(label: 'ФИО'));

      expect(fieldOf(tester).autocorrect, isTrue);
      expect(fieldOf(tester).enableSuggestions, isTrue);
    });

    testWidgets('readOnly: правка не проходит, поле не гаснет', (tester) async {
      final controller = TextEditingController(text: 'm.ivanova@mail.ru');
      addTearDown(controller.dispose);

      await pumpKit(
        tester,
        AppTextField(label: 'E-mail', controller: controller, readOnly: true),
      );

      expect(fieldOf(tester).readOnly, isTrue);
      expect(fieldOf(tester).enabled, isTrue);
      expect(controller.text, 'm.ivanova@mail.ru');
    });
  });

  group('AppTextArea', () {
    String text(int length) => List<String>.filled(length, 'а').join();

    /// Поле растёт по тексту — на экране оно всегда в скролле.
    Future<void> pumpArea(WidgetTester tester, AppTextArea area) =>
        pumpKit(tester, SingleChildScrollView(child: area));

    Text counter(WidgetTester tester, String value) =>
        tester.widget<Text>(find.text(value));

    testWidgets('счётчик «n / max», подпись слева', (tester) async {
      await pumpArea(
        tester,
        const AppTextArea(maxLength: 2000, counterLabel: 'Добавьте'),
      );
      await tester.enterText(find.byType(TextField), 'Пристав молчит');
      await tester.pump();

      expect(find.text('Добавьте'), findsOneWidget);
      expect(
        counter(tester, '14 / 2000').style?.color,
        AlgColors.light.onSurfaceMuted,
      );
    });

    testWidgets('за warnBefore до предела счётчик error', (tester) async {
      await pumpArea(tester, const AppTextArea(maxLength: 2000));

      await tester.enterText(find.byType(TextField), text(1899));
      await tester.pump();
      expect(
        counter(tester, '1899 / 2000').style?.color,
        AlgColors.light.onSurfaceMuted,
      );

      await tester.enterText(find.byType(TextField), text(1900));
      await tester.pump();
      expect(
        counter(tester, '1900 / 2000').style?.color,
        AlgColors.light.error,
      );
    });

    testWidgets('без warnBefore счётчик нейтральный до предела', (
      tester,
    ) async {
      final controller = TextEditingController();
      await pumpArea(
        tester,
        AppTextArea(maxLength: 500, warnBefore: null, controller: controller),
      );

      await tester.enterText(find.byType(TextField), text(500));
      await tester.pump();
      expect(
        counter(tester, '500 / 500').style?.color,
        AlgColors.light.onSurfaceMuted,
      );

      controller.text = text(501);
      await tester.pump();
      expect(counter(tester, '501 / 500').style?.color, AlgColors.light.error);
    });

    testWidgets('ввод сверх предела обрезается до предела', (tester) async {
      final controller = TextEditingController();
      await pumpArea(
        tester,
        AppTextArea(maxLength: 10, controller: controller),
      );

      await tester.enterText(find.byType(TextField), text(15));
      await tester.pump();

      expect(controller.text, text(10));
      expect(find.text('10 / 10'), findsOneWidget);
    });

    testWidgets('программный текст сверх предела не режется, стирать можно', (
      tester,
    ) async {
      final controller = TextEditingController(text: text(12));
      await pumpArea(
        tester,
        AppTextArea(maxLength: 10, warnBefore: 2, controller: controller),
      );

      expect(counter(tester, '12 / 10').style?.color, AlgColors.light.error);

      // Дописать нельзя, стереть — можно, хвост не пропадает.
      await tester.enterText(find.byType(TextField), text(13));
      expect(controller.text, text(12));
      await tester.enterText(find.byType(TextField), text(11));
      expect(controller.text, text(11));
    });

    testWidgets('длина — в кодовых точках, как в контракте', (tester) async {
      await pumpArea(tester, const AppTextArea(maxLength: 2000));

      await tester.enterText(find.byType(TextField), '😀а');
      await tester.pump();

      expect(find.text('2 / 2000'), findsOneWidget);
    });

    testWidgets('пустое поле — не ниже 200, текст его растит', (tester) async {
      final controller = TextEditingController();
      await pumpArea(
        tester,
        AppTextArea(maxLength: 2000, controller: controller),
      );
      final box = find.byType(DecoratedBox).first;

      expect(tester.getSize(box).height, 200);

      controller.text = List<String>.filled(20, 'строка').join('\n');
      await tester.pump();

      expect(tester.getSize(box).height, greaterThan(200));
    });

    testWidgets('тап по пустому месту коробки ставит фокус', (tester) async {
      final focus = FocusNode();
      await pumpArea(tester, AppTextArea(maxLength: 2000, focusNode: focus));

      await tester.tapAt(
        tester.getBottomLeft(find.byType(DecoratedBox).first) +
            const Offset(20, -20),
      );
      await tester.pump();

      expect(focus.hasFocus, isTrue);
    });
  });

  group('SearchField', () {
    testWidgets('пусто — без крестика; ввод — крестик и обработчик', (
      tester,
    ) async {
      final entered = <String>[];

      await pumpKit(
        tester,
        SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
          onChanged: entered.add,
        ),
      );

      expect(find.byIcon(AlgIcons.search), findsOneWidget);
      expect(find.byIcon(AlgIcons.close), findsNothing);

      await tester.enterText(find.byType(TextField), 'розыск');
      await tester.pump();

      expect(entered, <String>['розыск']);
      expect(find.byIcon(AlgIcons.close), findsOneWidget);
    });

    testWidgets('крестик очищает поле и зовёт обработчик с пустой строкой', (
      tester,
    ) async {
      final entered = <String>[];
      final controller = TextEditingController(text: 'розыск');
      addTearDown(controller.dispose);

      await pumpKit(
        tester,
        SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
          controller: controller,
          onChanged: entered.add,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Очистить поиск'));
      await tester.pump();

      expect(controller.text, isEmpty);
      expect(entered, <String>['']);
      expect(find.byIcon(AlgIcons.close), findsNothing);
    });

    testWidgets('высота 48, тач-зона крестика ≥ 48', (tester) async {
      await pumpKit(
        tester,
        SearchField(
          hint: 'Название документа',
          clearLabel: 'Очистить поиск',
          controller: TextEditingController(text: 'розыск'),
        ),
      );

      expect(
        tester.getSize(find.byType(AppTextField)).height,
        SearchField.height,
      );
      expect(
        tester.getSize(find.byType(IconAction)),
        const Size.square(AlgShapes.minTouch),
      );
    });
  });
}
