import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Виды `QuestionCard` AG-0027 (D66): поля, раскрытие, «Ничего из этого».
void main() {
  group('QuestionCard — поля', () {
    List<QuestionCardField> fields({String name = '', String? error}) =>
        <QuestionCardField>[
          QuestionCardField(label: 'Название', value: name, errorText: error),
          const QuestionCardField(label: 'Адрес', value: '', maxLength: 5),
        ];

    Future<List<String>> pumpFields(
      WidgetTester tester, {
      String name = '',
      bool isUnknown = false,
      String? error,
    }) async {
      final events = <String>[];
      await pumpKit(
        tester,
        QuestionCard(
          number: 1,
          question: 'Работодатель',
          kind: QuestionCardKind.fields,
          options: const [],
          fields: fields(name: name, error: error),
          isUnknown: isUnknown,
          unknown: QuestionCardUnknown.toggle,
          isError: error != null,
          onOptionTap: (_) {},
          onFieldChanged: (index, text) => events.add('field $index $text'),
          onUnknownTap: () => events.add('unknown'),
        ),
      );

      return events;
    }

    testWidgets('ввод — индекс поля и текст; предел в кодовых точках', (
      tester,
    ) async {
      final events = await pumpFields(tester);

      await tester.enterText(find.byType(TextField).first, 'ООО');
      await tester.enterText(find.byType(TextField).last, 'Москва, Лесная');

      expect(events, ['field 0 ООО', 'field 1 Москв']);
    });

    testWidgets('«Не знаю» — поля выключены, галка, нажатие сообщается', (
      tester,
    ) async {
      final events = await pumpFields(tester, isUnknown: true);

      final states = tester
          .widgetList<AppTextField>(find.byType(AppTextField))
          .map((field) => field.state);
      expect(states, everyElement(FieldState.disabled));
      expect(find.byIcon(AlgIcons.check), findsOneWidget);
      expect(find.text('Выбрать'), findsNothing);

      await tester.tap(find.text('Не знаю'));
      expect(events, ['unknown']);
    });

    testWidgets('без onFieldChanged — ввод заблокирован', (tester) async {
      await pumpKit(
        tester,
        QuestionCard(
          number: 1,
          question: 'Работодатель',
          kind: QuestionCardKind.fields,
          options: const [],
          fields: fields(name: 'ООО'),
          isUnknown: false,
          unknown: QuestionCardUnknown.toggle,
          onOptionTap: (_) {},
          onUnknownTap: () {},
        ),
      );

      final inputs = tester.widgetList<AppTextField>(find.byType(AppTextField));
      expect(inputs.every((field) => field.readOnly), isTrue);

      await tester.enterText(find.byType(TextField).first, 'Другое');
      await tester.pump();
      expect(find.text('ООО'), findsOneWidget);
    });

    testWidgets('значение снаружи — поле его перенимает', (tester) async {
      await pumpFields(tester, name: 'ООО «Ромашка»');
      expect(find.text('ООО «Ромашка»'), findsOneWidget);

      await pumpFields(tester);
      expect(find.text('ООО «Ромашка»'), findsNothing);
    });

    testWidgets('ошибка — у поля и граница карточки', (tester) async {
      await pumpFields(tester, error: 'Заполните поле');

      expect(find.text('Заполните поле'), findsOneWidget);
      expect(
        tester.widget<AppTextField>(find.byType(AppTextField).first).state,
        FieldState.error,
      );
      final panel = tester.widget<GlassPanel>(find.byType(GlassPanel));
      expect(panel.borderColor, isNotNull);
    });
  });

  group('QuestionCard — раскрытие', () {
    const options = <QuestionCardOption>[
      QuestionCardOption(label: 'Да', isSelected: true),
      QuestionCardOption(label: 'Нет', isSelected: false),
      QuestionCardOption(label: 'Не знаю', isSelected: false),
    ];

    testWidgets('раскрытие под своим вариантом, ссылки «Не знаю» нет', (
      tester,
    ) async {
      await pumpKit(
        tester,
        QuestionCard(
          number: 2,
          question: 'Больничный?',
          kind: QuestionCardKind.single,
          options: options,
          isUnknown: false,
          unknown: QuestionCardUnknown.none,
          followUpIndex: 0,
          followUp: const QuestionYearPeriodField(
            from: '2022',
            to: '',
            onFromChanged: null,
            onToChanged: null,
          ),
          onOptionTap: (_) {},
          onUnknownTap: () {},
        ),
        surfaceSize: const Size(390, 900),
      );

      expect(find.byType(TextLink), findsNothing);
      expect(find.text('Не знаю'), findsOneWidget);
      final yes = tester.getTopLeft(find.text('Да')).dy;
      final period = tester.getTopLeft(find.text('Период')).dy;
      final no = tester.getTopLeft(find.text('Нет')).dy;
      expect(yes < period && period < no, isTrue);
      expect(find.text('2022'), findsOneWidget);
    });

    testWidgets('строка ошибки под вариантами', (tester) async {
      await pumpKit(
        tester,
        QuestionCard(
          number: 2,
          question: 'Больничный?',
          kind: QuestionCardKind.single,
          options: options,
          isUnknown: false,
          unknown: QuestionCardUnknown.none,
          isError: true,
          errorText: 'Выберите ответ',
          onOptionTap: (_) {},
          onUnknownTap: () {},
        ),
      );

      expect(find.text('Выберите ответ'), findsOneWidget);
      expect(find.byIcon(AlgIcons.error), findsOneWidget);
    });
  });

  group('QuestionYearPeriodField', () {
    testWidgets('только цифры, не больше четырёх', (tester) async {
      final from = <String>[];
      final to = <String>[];
      await pumpKit(
        tester,
        QuestionYearPeriodField(
          from: '',
          to: '',
          onFromChanged: from.add,
          onToChanged: to.add,
        ),
      );

      await tester.enterText(find.byType(TextField).first, '20a225');
      await tester.enterText(find.byType(TextField).last, '2024');

      expect(from.last, '2022');
      expect(to, ['2024']);
      expect(find.text('ГГГГ'), findsNWidgets(2));
    });

    testWidgets('«По сегодня»: строка переключает, «По год» выключено (D67)', (
      tester,
    ) async {
      final toToday = <bool>[];
      await pumpKit(
        tester,
        QuestionYearPeriodField(
          from: '2022',
          to: '',
          onFromChanged: (_) {},
          onToChanged: (_) {},
          onToTodayChanged: toToday.add,
        ),
      );

      expect(find.byType(AppSwitch), findsOneWidget);
      await tester.tap(find.text('По сегодня'));
      expect(toToday, [true]);

      await pumpKit(
        tester,
        QuestionYearPeriodField(
          from: '2022',
          to: '',
          isToToday: true,
          onFromChanged: (_) {},
          onToChanged: (_) {},
          onToTodayChanged: toToday.add,
        ),
      );

      expect(find.text('Сегодня'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).last).enabled,
        isFalse,
      );
    });

    testWidgets('ошибка — оба поля в ошибке и строка', (tester) async {
      await pumpKit(
        tester,
        const QuestionYearPeriodField(
          from: '',
          to: '',
          onFromChanged: null,
          onToChanged: null,
          errorText: 'Укажите период',
        ),
      );

      final states = tester
          .widgetList<AppTextField>(find.byType(AppTextField))
          .map((field) => field.state);
      expect(states, everyElement(FieldState.error));
      expect(find.text('Укажите период'), findsOneWidget);
    });
  });

  group('QuestionCard — «Ничего из этого»', () {
    const options = <QuestionCardOption>[
      QuestionCardOption(
        label: 'Ничего из этого',
        isSelected: false,
        isExclusive: true,
      ),
      QuestionCardOption(label: 'Не управляет ТС', isSelected: false),
      QuestionCardOption(label: 'Инвалид', isSelected: false),
    ];

    Future<List<int>> pumpExclusive(
      WidgetTester tester, {
      bool isUnknown = false,
    }) async {
      final taps = <int>[];
      await pumpKit(
        tester,
        QuestionCard(
          number: 3,
          question: 'Что из этого относится к должнику?',
          kind: QuestionCardKind.multi,
          options: options,
          isUnknown: isUnknown,
          unknown: QuestionCardUnknown.toggle,
          onOptionTap: taps.add,
          onUnknownTap: () {},
        ),
      );

      return taps;
    }

    testWidgets('исключающий — в конце за разделителем, индекс исходный', (
      tester,
    ) async {
      final taps = await pumpExclusive(tester);

      expect(find.byType(Divider), findsOneWidget);
      final none = tester.getTopLeft(find.text('Ничего из этого')).dy;
      final last = tester.getTopLeft(find.text('Инвалид')).dy;
      expect(none, greaterThan(last));

      await tester.tap(find.text('Ничего из этого'));
      await tester.tap(find.text('Не управляет ТС'));
      expect(taps, [0, 1]);
    });

    testWidgets('«Не знаю» переключателем — варианты выключены', (
      tester,
    ) async {
      final taps = await pumpExclusive(tester, isUnknown: true);

      final rows = tester.widgetList<ChecklistRow>(find.byType(ChecklistRow));
      expect(rows.every((row) => row.onChanged == null && row.isMuted), isTrue);

      await tester.tap(find.text('Инвалид'));
      expect(taps, isEmpty);
    });
  });
}
