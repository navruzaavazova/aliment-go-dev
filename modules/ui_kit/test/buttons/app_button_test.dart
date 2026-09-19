import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('AppButton', () {
    testWidgets('нажатие доходит до обработчика', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(label: 'Разобрать ситуацию', onTap: () => taps++),
      );
      await tester.tap(find.byType(AppButton));

      expect(taps, 1);
    });

    testWidgets('выключенная кнопка не нажимается', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(
          label: 'Разобрать ситуацию',
          onTap: () => taps++,
          isEnabled: false,
        ),
      );
      await tester.tap(find.byType(AppButton));

      expect(taps, 0);
    });

    testWidgets('во время загрузки повторное нажатие не проходит', (
      tester,
    ) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(label: 'Отправляем…', onTap: () => taps++, isLoading: true),
        settle: false,
      );
      await tester.tap(find.byType(AppButton));

      expect(taps, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('labelStyle меняет метку, цвет по-прежнему ставит кнопка', (
      tester,
    ) async {
      await pumpKit(
        tester,
        AppButton(
          label: 'Скачать все документы',
          onTap: () {},
          labelStyle: AlgTypography.buttonDense,
        ),
      );

      final style = tester
          .widget<Text>(find.text('Скачать все документы'))
          .style;

      expect(style?.fontSize, 15);
      expect(style?.fontWeight, FontWeight.w700);
      expect(style?.color, AlgColors.light.onPrimary);
    });

    testWidgets('без labelStyle метка берёт стиль размера', (tester) async {
      await pumpKit(tester, AppButton(label: 'Далее', onTap: () {}));

      expect(tester.widget<Text>(find.text('Далее')).style?.fontSize, 16);
    });

    testWidgets('isBusy показывает спиннер, но кнопку не гасит', (
      tester,
    ) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(
          label: 'Скачать все документы',
          onTap: () => taps++,
          isBusy: true,
        ),
        settle: false,
      );
      await tester.tap(find.byType(AppButton));

      // В этом и вся разница с `isLoading`: счётчик пересчитывается в фоне,
      // а нажать кнопку можно — гасить действие из-за фонового запроса нельзя.
      expect(taps, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('размер задаёт высоту и начертание', (tester) async {
      await pumpKit(
        tester,
        AppButton(
          label: 'Ситуация изменилась',
          onTap: () {},
          size: ButtonSize.md50,
        ),
      );

      expect(
        tester.getSize(find.byType(AppButton)).height,
        ButtonSize.md50.height,
      );
      expect(
        tester.widget<Text>(find.text('Ситуация изменилась')).style?.fontSize,
        AlgTypography.buttonSm.fontSize,
      );
    });

    testWidgets('expanded: false сжимает кнопку по содержимому', (
      tester,
    ) async {
      await pumpKit(
        tester,
        Row(
          children: <Widget>[
            AppButton(label: 'Далее', onTap: () {}, expanded: false),
          ],
        ),
      );

      // Ширина экрана в pumpKit — 390 минус отступы; кнопка обязана быть уже.
      expect(tester.getSize(find.byType(AppButton)).width, lessThan(200));
    });

    testWidgets('иконка перед текстом показывается', (tester) async {
      await pumpKit(
        tester,
        AppButton(label: 'Скачать', onTap: () {}, leading: AlgIcons.download),
      );

      expect(find.byIcon(AlgIcons.download), findsOneWidget);
    });

    testWidgets('доступность: кнопка с подписью и признаком выключенности', (
      tester,
    ) async {
      await pumpKit(
        tester,
        AppButton(label: 'Открыть спор', onTap: () {}, isEnabled: false),
      );

      final semantics = tester.getSemantics(
        find.bySemanticsLabel('Открыть спор'),
      );

      expect(
        semantics,
        isSemantics(label: 'Открыть спор', isButton: true, isEnabled: false),
      );
    });
  });

  group('AppButton — палитра выключенной', () {
    /// Оформление плашки кнопки: фон, рамка и тень читаются отсюда.
    BoxDecoration decorationOf(WidgetTester tester) =>
        tester
                .widget<DecoratedBox>(
                  find.descendant(
                    of: find.byType(AppButton),
                    matching: find.byType(DecoratedBox),
                  ),
                )
                .decoration
            as BoxDecoration;

    Color? labelColorOf(WidgetTester tester, String label) =>
        tester.widget<Text>(find.text(label)).style?.color;

    /// Выключенная primary по спеке: нейтральная плашка с рамкой, без тени.
    void expectOffPalette(WidgetTester tester, AlgColors colors) {
      final decoration = decorationOf(tester);

      expect(decoration.color, colors.hairline);
      expect(decoration.border, Border.all(color: colors.outlineVariant));
      expect(decoration.boxShadow, isNull);
      expect(labelColorOf(tester, 'Разобрать ситуацию'), colors.onSurfaceMuted);
    }

    testWidgets('onTap: null гасит кнопку так же, как isEnabled: false', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const AppButton(label: 'Разобрать ситуацию', onTap: null),
      );

      expectOffPalette(tester, AlgColors.light);
    });

    testWidgets('isEnabled: false даёт ту же палитру', (tester) async {
      await pumpKit(
        tester,
        AppButton(label: 'Разобрать ситуацию', onTap: () {}, isEnabled: false),
      );

      expectOffPalette(tester, AlgColors.light);
    });

    testWidgets('в тёмной теме выключенная берёт токены тёмной палитры', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const AppButton(label: 'Разобрать ситуацию', onTap: null),
        brightness: Brightness.dark,
      );

      expectOffPalette(tester, AlgColors.dark);
    });

    testWidgets('загрузка гасит кнопку даже с живым onTap, спиннер остаётся', (
      tester,
    ) async {
      const colors = AlgColors.light;

      await pumpKit(
        tester,
        AppButton(label: 'Отправляем…', onTap: () {}, isLoading: true),
        settle: false,
      );

      final decoration = decorationOf(tester);

      expect(decoration.color, colors.hairline);
      expect(decoration.border, Border.all(color: colors.outlineVariant));
      expect(labelColorOf(tester, 'Отправляем…'), colors.onSurfaceMuted);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('свечение primaryGlow гаснет вместе с кнопкой', (tester) async {
      await pumpKit(
        tester,
        AppButton(
          label: 'Разобрать ситуацию',
          onTap: () {},
          variant: ButtonVariant.primaryGlow,
        ),
      );

      expect(decorationOf(tester).boxShadow, isNotNull);

      await pumpKit(
        tester,
        const AppButton(
          label: 'Разобрать ситуацию',
          onTap: null,
          variant: ButtonVariant.primaryGlow,
        ),
      );

      expectOffPalette(tester, AlgColors.light);
    });
  });

  group('AppButton — заливка', () {
    const label = 'Готовим план…';

    /// Доля ширины кнопки, которую занимает полоса; `null` — полосы нет.
    double? barExtent(WidgetTester tester) {
      final bar = find.descendant(
        of: find.byType(AppButton),
        matching: find.byType(FractionallySizedBox),
      );

      return bar.evaluate().isEmpty
          ? null
          : tester.widget<FractionallySizedBox>(bar).widthFactor;
    }

    /// Кнопка, фазу которой тест меняет на лету — как блок экрана.
    Future<ValueNotifier<ButtonFill>> pumpFill(
      WidgetTester tester, {
      ButtonFill initial = ButtonFill.running,
      bool disableAnimations = false,
      VoidCallback? onTap,
    }) async {
      final fill = ValueNotifier<ButtonFill>(initial);
      addTearDown(fill.dispose);

      await pumpKit(
        tester,
        Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: disableAnimations),
            child: ValueListenableBuilder<ButtonFill>(
              valueListenable: fill,
              builder: (context, value, _) => AppButton(
                label: label,
                onTap: onTap ?? () {},
                variant: ButtonVariant.primaryGlow,
                fill: value,
              ),
            ),
          ),
        ),
        settle: false,
      );

      return fill;
    }

    testWidgets('идёт заливка — нажатие не проходит, подпись на месте', (
      tester,
    ) async {
      var taps = 0;

      await pumpFill(tester, onTap: () => taps++);
      await tester.tap(find.byType(AppButton));

      expect(taps, 0);
      expect(find.text(label), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('первая фаза доходит до 90 % и держится там', (tester) async {
      await pumpFill(tester);

      expect(barExtent(tester), 0);

      await tester.pump(AppButton.fillRunDuration ~/ 2);

      expect(barExtent(tester), inExclusiveRange(0, AppButton.fillRunExtent));

      await tester.pump(AppButton.fillRunDuration);
      await tester.pump(const Duration(seconds: 3));

      expect(barExtent(tester), AppButton.fillRunExtent);
    });

    testWidgets(
      'данные раньше конца фазы 1 — она дорисовывается, потом 100 %',
      (tester) async {
        final fill = await pumpFill(tester);

        await tester.pump(const Duration(milliseconds: 100));
        fill.value = ButtonFill.completing;
        await tester.pump(const Duration(milliseconds: 200));

        // Фаза 1 не обрезана: полоса ещё в пути к 90 %, а не прыгнула к концу.
        expect(barExtent(tester), lessThan(AppButton.fillRunExtent));

        await tester.pump(AppButton.fillRunDuration);
        await tester.pump(AppButton.fillCompleteDuration);
        await tester.pump();

        expect(barExtent(tester), 1);
      },
    );

    testWidgets('из удержания на 90 % дотягивает до конца за вторую фазу', (
      tester,
    ) async {
      final fill = await pumpFill(tester);

      await tester.pump(AppButton.fillRunDuration);
      await tester.pump();
      fill.value = ButtonFill.completing;
      await tester.pump();
      await tester.pump(AppButton.fillCompleteDuration);
      await tester.pump();

      expect(barExtent(tester), 1);
    });

    testWidgets('отмена гасит полосу и возвращает кнопку', (tester) async {
      var taps = 0;
      final fill = await pumpFill(tester, onTap: () => taps++);

      await tester.pump(const Duration(milliseconds: 200));
      fill.value = ButtonFill.none;
      await tester.pumpAndSettle();

      expect(barExtent(tester), isNull);

      await tester.tap(find.byType(AppButton));

      expect(taps, 1);
    });

    testWidgets('«уменьшить движение» — полоса встаёт на место без анимации', (
      tester,
    ) async {
      final fill = await pumpFill(tester, disableAnimations: true);

      expect(barExtent(tester), AppButton.fillRunExtent);

      fill.value = ButtonFill.completing;
      await tester.pump();

      expect(barExtent(tester), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('цвета трека и полосы — токены темы', (tester) async {
      await pumpFill(tester, disableAnimations: true);

      final colors = <Color?>[
        for (final box in tester.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(DecoratedBox),
          ),
        ))
          (box.decoration as BoxDecoration).color,
      ];

      expect(colors, contains(AlgColors.light.primaryFillTrack));
      expect(colors, contains(AlgColors.light.primaryFillBar));
    });
  });

  group('AppButton — тач-зона', () {
    testWidgets('sm46: вид 46, зона нажатия 48, поля нажимаются', (
      tester,
    ) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(
          label: 'Не знаю',
          onTap: () => taps++,
          variant: ButtonVariant.text,
          size: ButtonSize.sm46,
        ),
      );

      final zone = tester.getRect(find.byType(AppButton));
      final surface = tester.getRect(find.byType(InkWell));

      expect(zone.height, AlgShapes.minTouch);
      expect(surface.height, ButtonSize.sm46.height);

      // Поле над видимой кнопкой — в зоне нажатия.
      await tester.tapAt(Offset(zone.center.dx, zone.top + 0.5));
      await tester.tap(find.byType(InkWell));

      expect(taps, 2);
    });

    testWidgets('выключенная sm46 не нажимается и по полям', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        AppButton(
          label: 'Не знаю',
          onTap: () => taps++,
          size: ButtonSize.sm46,
          isEnabled: false,
        ),
      );

      final zone = tester.getRect(find.byType(AppButton));
      await tester.tapAt(Offset(zone.center.dx, zone.top + 0.5));
      await tester.tap(find.byType(InkWell));

      expect(taps, 0);
      expect(zone.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    });

    testWidgets('lg54 и md50 полей не добавляют', (tester) async {
      await pumpKit(
        tester,
        AppButton(label: 'Продолжить', onTap: () {}, size: ButtonSize.md50),
      );

      // Внешнего детектора полей нет: свой `GestureDetector` у `InkWell`
      // есть всегда, поэтому ищем именно тот, что снаружи кнопки.
      expect(
        find.ancestor(
          of: find.byType(MergeSemantics),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
      expect(
        tester.getSize(find.byType(AppButton)).height,
        ButtonSize.md50.height,
      );
    });
  });

  group('AppButton.contentWidth и ButtonPair', () {
    test('иконка и спиннер прибавляют ширину иконки и промежутка', () {
      const scaler = TextScaler.noScaling;
      final plain = AppButton(label: 'Скачать .docx', onTap: () {});
      final withIcon = AppButton(
        label: 'Скачать .docx',
        onTap: () {},
        leading: AlgIcons.download,
      );
      final loading = AppButton(
        label: 'Скачать .docx',
        onTap: () {},
        isLoading: true,
      );

      final extra = withIcon.contentWidth(scaler) - plain.contentWidth(scaler);

      expect(extra, AlgShapes.iconSm + 10);
      expect(loading.contentWidth(scaler), withIcon.contentWidth(scaler));
    });

    testWidgets('иконка переводит пару в столбик там, где текст влезает', (
      tester,
    ) async {
      AppButton share({IconData? icon}) => AppButton(
        label: 'Поделиться',
        onTap: () {},
        variant: ButtonVariant.secondary,
        leading: icon,
      );
      AppButton download({IconData? icon}) => AppButton(
        label: 'Скачать .docx',
        onTap: () {},
        variant: ButtonVariant.primaryGlow,
        leading: icon,
      );

      // Ширина холста — такая, что без иконок пара влезает в строку с запасом
      // 3, а иконка (20 + 10) этот запас съедает: половина строки =
      // подпись + поля 2 × 12 + 3.
      final label = download().contentWidth(TextScaler.noScaling);
      final half = label + 24 + 3;
      final width = half * 2 + 8 + 40;

      Future<bool> isStacked({required bool withIcons}) async {
        await pumpKit(
          tester,
          ButtonPair(
            start: share(icon: withIcons ? AlgIcons.chatBubble : null),
            end: download(icon: withIcons ? AlgIcons.download : null),
          ),
          surfaceSize: Size(width, 400),
        );

        return tester.getRect(find.text('Скачать .docx')).top >
            tester.getRect(find.text('Поделиться')).bottom;
      }

      expect(await isStacked(withIcons: false), isFalse);
      expect(await isStacked(withIcons: true), isTrue);
      expect(
        tester
            .renderObject<RenderParagraph>(find.text('Скачать .docx'))
            .didExceedMaxLines,
        isFalse,
      );
    });
  });

  group('IconCircleButton', () {
    testWidgets('тач-зона не меньше минимальной, кружок остаётся 38', (
      tester,
    ) async {
      await pumpKit(
        tester,
        IconCircleButton(
          icon: AlgIcons.arrowBack,
          onTap: () {},
          semanticLabel: 'Назад',
        ),
      );

      expect(
        tester.getSize(find.byType(IconCircleButton)),
        const Size(AlgShapes.minTouch, AlgShapes.minTouch),
      );
      expect(
        tester.getSize(find.byType(InkWell)),
        const Size(IconCircleButton.size, IconCircleButton.size),
      );
    });

    testWidgets('нажатие и подпись для скринридера', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        IconCircleButton(
          icon: AlgIcons.download,
          onTap: () => taps++,
          variant: IconButtonVariant.primary,
          semanticLabel: 'Скачать',
        ),
      );
      await tester.tap(find.byType(IconCircleButton));

      expect(taps, 1);
      expect(
        tester.getSemantics(find.byType(IconCircleButton).first).label,
        'Скачать',
      );
    });
  });
}
