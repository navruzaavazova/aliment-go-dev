import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('ScreenHeader', () {
    testWidgets('back: заголовок, контекст и возврат', (tester) async {
      var backTaps = 0;

      await pumpKit(
        tester,
        ScreenHeader(
          title: 'Иванов П. А.',
          subtitle: 'План от 18 сентября',
          onLeadingTap: () => backTaps++,
        ),
      );

      expect(find.text('Иванов П. А.'), findsOneWidget);
      expect(find.text('План от 18 сентября'), findsOneWidget);
      expect(find.byType(StepProgress), findsNothing);

      await tester.tap(find.bySemanticsLabel('Назад'));
      expect(backTaps, 1);
    });

    testWidgets('progress рисует полосу под контекстом с отступом 10', (
      tester,
    ) async {
      await pumpKit(
        tester,
        ScreenHeader(
          title: 'Должник',
          subtitle: 'Анкета · шаг 2 из 5',
          progress: 0.4,
          onLeadingTap: () {},
        ),
      );

      final subtitle = tester.getRect(find.text('Анкета · шаг 2 из 5'));
      final progress = tester.getRect(find.byType(StepProgress));

      expect(progress.top, greaterThanOrEqualTo(subtitle.bottom));
      expect(
        progress.top - tester.getRect(find.byType(IconCircleButton)).bottom,
        AlgLayout.progressGapTop,
      );
    });

    testWidgets('поля шапки — AlgLayout.headerPadding', (tester) async {
      await pumpKit(
        tester,
        ScreenHeader(title: 'Должник', subtitle: 'Анкета', onLeadingTap: () {}),
        padding: EdgeInsets.zero,
      );

      final header = tester.getRect(find.byType(ScreenHeader));
      final back = tester.getRect(find.byType(IconCircleButton));

      expect(back.left - header.left, AlgLayout.headerPadding.left);
      expect(back.top - header.top, AlgLayout.headerPadding.top);
    });

    testWidgets('кнопка «назад» — тач-зона 48', (tester) async {
      await pumpKit(
        tester,
        ScreenHeader(title: 'Должник', subtitle: 'Анкета', onLeadingTap: () {}),
      );

      expect(
        tester.getSize(find.byType(IconCircleButton)),
        const Size.square(AlgShapes.minTouch),
      );
    });

    testWidgets('длинный заголовок и контекст режутся, шапка не ломается', (
      tester,
    ) async {
      await pumpKit(
        tester,
        ScreenHeader(
          title: 'Заявление о розыске должника и его имущества ' * 2,
          subtitle: 'Иванов Пётр Александрович · план от 18 сентября ' * 2,
          onLeadingTap: () {},
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets('back без подзаголовка — экран вне дела, один заголовок', (
      tester,
    ) async {
      await pumpKit(
        tester,
        ScreenHeader(title: 'Профиль', onLeadingTap: () {}),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Профиль'), findsOneWidget);
      expect(find.bySemanticsLabel('Назад'), findsOneWidget);
    });

    testWidgets('back с крестиком — подпись «Закрыть», тот же обработчик', (
      tester,
    ) async {
      var closeTaps = 0;

      await pumpKit(
        tester,
        ScreenHeader(
          title: 'Удаление аккаунта',
          subtitle: 'шаг 2 из 2',
          leadingIcon: AlgIcons.close,
          onLeadingTap: () => closeTaps++,
        ),
      );
      await tester.tap(find.bySemanticsLabel('Закрыть'));

      expect(closeTaps, 1);
      expect(find.byIcon(AlgIcons.close), findsOneWidget);
    });

    testWidgets('modal: крестик и подтверждение', (tester) async {
      var closeTaps = 0;
      var actionTaps = 0;

      await pumpKit(
        tester,
        ScreenHeader(
          variant: HeaderVariant.modal,
          title: 'Изменить факты',
          onLeadingTap: () => closeTaps++,
          actionLabel: 'Готово',
          onAction: () => actionTaps++,
        ),
      );

      await tester.tap(find.bySemanticsLabel('Закрыть'));
      await tester.tap(find.text('Готово'));

      expect(closeTaps, 1);
      expect(actionTaps, 1);
    });

    test('варианты шапки: home olamiz не перенесён', () {
      expect(HeaderVariant.values, <HeaderVariant>[
        HeaderVariant.back,
        HeaderVariant.modal,
      ]);
    });
  });

  group('ScreenHeader без «назад»', () {
    testWidgets('без onLeadingTap кнопки нет, высота шапки та же', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const ScreenHeader(title: 'Вход', subtitle: 'или создайте аккаунт'),
        padding: EdgeInsets.zero,
      );

      final header = tester.getRect(find.byType(ScreenHeader));
      final title = tester.getRect(find.text('Вход'));

      expect(find.byType(IconCircleButton), findsNothing);
      expect(
        header.height,
        AlgLayout.headerPadding.vertical + AlgShapes.minTouch,
      );
      expect(title.left - header.left, AlgLayout.headerPadding.left);
    });
  });
}
