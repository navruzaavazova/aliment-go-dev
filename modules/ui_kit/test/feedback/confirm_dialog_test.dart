import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  const sent = ConfirmDialog(
    tone: ConfirmDialogTone.success,
    title: 'Ссылка отправлена',
    message: 'Письмо ушло на m.ivanova@mail.ru. Ссылка действует час.',
    actionLabel: 'Перейти ко входу',
  );

  const failed = ConfirmDialog(
    tone: ConfirmDialogTone.error,
    title: 'Письмо не отправилось',
    message: 'Сервис почты не ответил. Аккаунт в порядке.',
    actionLabel: 'Попробовать ещё раз',
    secondaryLabel: 'Вернуться ко входу',
  );

  /// Экран с кнопкой, которая показывает [dialog]; итоги показа копятся
  /// в возвращённом списке. [reduceMotion] — «уменьшить движение» в системе.
  Future<List<ConfirmDialogAction?>> pumpHost(
    WidgetTester tester,
    ConfirmDialog dialog, {
    bool reduceMotion = false,
    double textScale = 1,
    Size surfaceSize = const Size(390, 844),
  }) async {
    final results = <ConfirmDialogAction?>[];

    await pumpKit(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: Builder(
            builder: (context) => AppButton(
              label: 'Показать',
              onTap: () => unawaited(dialog.show(context).then(results.add)),
            ),
          ),
        ),
      ),
      textScale: textScale,
      surfaceSize: surfaceSize,
    );

    return results;
  }

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('Показать'));
    await tester.pumpAndSettle();
  }

  group('ConfirmDialog.show — итог', () {
    testWidgets('главная кнопка закрывает диалог с primary', (tester) async {
      final results = await pumpHost(tester, sent);
      await open(tester);

      await tester.tap(find.text('Перейти ко входу'));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(results, <ConfirmDialogAction?>[ConfirmDialogAction.primary]);
    });

    testWidgets('ссылка под кнопкой — secondary', (tester) async {
      final results = await pumpHost(tester, failed);
      await open(tester);

      await tester.tap(find.text('Вернуться ко входу'));
      await tester.pumpAndSettle();

      expect(results, <ConfirmDialogAction?>[ConfirmDialogAction.secondary]);
    });

    testWidgets('колбэк экземпляра зовётся, диалог всё равно закрывается', (
      tester,
    ) async {
      var taps = 0;
      final results = await pumpHost(
        tester,
        ConfirmDialog(
          tone: ConfirmDialogTone.success,
          title: 'Ссылка отправлена',
          message: 'Письмо ушло.',
          actionLabel: 'Перейти ко входу',
          onAction: () => taps++,
        ),
      );
      await open(tester);

      await tester.tap(find.text('Перейти ко входу'));
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(results, <ConfirmDialogAction?>[ConfirmDialogAction.primary]);
    });
  });

  group('ConfirmDialog.show — модальность', () {
    testWidgets('тап по скриму диалог не закрывает', (tester) async {
      final results = await pumpHost(tester, sent);
      await open(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('скрим — токен scrim', (tester) async {
      await pumpHost(tester, sent);
      await open(tester);

      expect(
        tester.widget<ModalBarrier>(find.byType(ModalBarrier).last).color,
        AlgColors.light.scrim,
      );
    });

    testWidgets('системная «назад» при втором выходе — это он', (tester) async {
      final results = await pumpHost(tester, failed);
      await open(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(results, <ConfirmDialogAction?>[ConfirmDialogAction.secondary]);
    });

    testWidgets('системная «назад» без второго выхода — закрытие, null', (
      tester,
    ) async {
      final results = await pumpHost(tester, sent);
      await open(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(results, <ConfirmDialogAction?>[null]);
    });
  });

  group('ConfirmDialog.show — движение', () {
    testWidgets('карточка въезжает на 8 снизу за 200 мс', (tester) async {
      await pumpHost(tester, sent);

      await tester.tap(find.text('Показать'));
      await tester.pump();
      final start = tester.getRect(find.byType(ConfirmDialog));

      await tester.pump(ConfirmDialog.motion);
      final end = tester.getRect(find.byType(ConfirmDialog));

      expect(start.top - end.top, closeTo(ConfirmDialog.slideOffset, 0.01));
    });

    testWidgets('«уменьшить движение»: сразу на месте, без сдвига', (
      tester,
    ) async {
      await pumpHost(tester, sent, reduceMotion: true);

      await tester.tap(find.text('Показать'));
      await tester.pump();
      final first = tester.getRect(find.byType(ConfirmDialog));
      final opacity = tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.byType(ConfirmDialog),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;

      await tester.pumpAndSettle();

      expect(opacity, 1);
      expect(tester.getRect(find.byType(ConfirmDialog)), first);
    });
  });

  group('ConfirmDialog — карточка', () {
    testWidgets('поля от краёв экрана — 24', (tester) async {
      await pumpHost(tester, sent);
      await open(tester);

      final card = tester.getRect(find.byType(ConfirmDialog));

      expect(card.left, ConfirmDialog.screenMargin);
      expect(card.right, 390 - ConfirmDialog.screenMargin);
    });

    testWidgets('тон задаёт иконку: success — check_circle, error — error', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const Column(children: <Widget>[sent, SizedBox(height: 8), failed]),
      );

      expect(find.byIcon(AlgIcons.checkCircle), findsOneWidget);
      expect(find.byIcon(AlgIcons.error), findsOneWidget);
      expect(
        tester.widget<Icon>(find.byIcon(AlgIcons.checkCircle)).color,
        AlgColors.light.success,
      );
      expect(
        tester.widget<Icon>(find.byIcon(AlgIcons.error)).color,
        AlgColors.light.error,
      );
    });

    testWidgets('скринридер объявляет диалог по заголовку', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpHost(tester, sent);
      await open(tester);

      expect(
        tester.getSemantics(find.byType(ConfirmDialog)),
        isSemantics(
          label: 'Ссылка отправлена',
          scopesRoute: true,
          namesRoute: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
      await pumpHost(
        tester,
        failed,
        textScale: 1.3,
        surfaceSize: const Size(360, 640),
      );
      await open(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Вернуться ко входу'), findsOneWidget);
    });
  });

  group('ConfirmDialog · стена аккаунта', () {
    const wall = ConfirmDialog(
      tone: ConfirmDialogTone.account,
      title: 'Нужен аккаунт',
      message: 'Регистрация займёт минуту, анкета и описание сохранены.',
      actionLabel: 'Создать аккаунт',
      secondaryLabel: 'У меня уже есть аккаунт',
      secondaryStyle: ConfirmSecondaryStyle.button,
      backBehavior: ConfirmBackBehavior.dismiss,
    );

    testWidgets('замок accentText, второе действие — кнопка secondary', (
      tester,
    ) async {
      await pumpHost(tester, wall);
      await open(tester);

      expect(
        tester.widget<Icon>(find.byIcon(AlgIcons.lock)).color,
        AlgColors.light.accentText,
      );
      final secondary = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'У меня уже есть аккаунт'),
      );
      expect(secondary.variant, ButtonVariant.secondary);
      expect(secondary.size, ButtonSize.lg54);
      expect(find.byType(TextLink), findsNothing);
    });

    testWidgets('кнопки дают primary и secondary', (tester) async {
      final results = await pumpHost(tester, wall);
      await open(tester);
      await tester.tap(find.text('Создать аккаунт'));
      await tester.pumpAndSettle();
      await open(tester);
      await tester.tap(find.text('У меня уже есть аккаунт'));
      await tester.pumpAndSettle();

      expect(results, <ConfirmDialogAction?>[
        ConfirmDialogAction.primary,
        ConfirmDialogAction.secondary,
      ]);
    });

    testWidgets('скрим не закрывает', (tester) async {
      final results = await pumpHost(tester, wall);
      await open(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('«назад» закрывает без выбора — null', (tester) async {
      final results = await pumpHost(tester, wall);
      await open(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(results, <ConfirmDialogAction?>[null]);
    });

    testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
      await pumpHost(
        tester,
        wall,
        textScale: 2,
        surfaceSize: const Size(360, 640),
      );
      await open(tester);

      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('У меня уже есть аккаунт'),
        100,
      );
      expect(find.text('У меня уже есть аккаунт'), findsOneWidget);
    });
  });

  group('ConfirmDialog · крестик', () {
    const closable = ConfirmDialog(
      tone: ConfirmDialogTone.account,
      title: 'Нужен аккаунт',
      message: 'Регистрация займёт минуту, анкета и описание сохранены.',
      actionLabel: 'Создать аккаунт',
      secondaryLabel: 'У меня уже есть аккаунт',
      secondaryStyle: ConfirmSecondaryStyle.button,
      backBehavior: ConfirmBackBehavior.dismiss,
      showClose: true,
      closeSemanticsLabel: 'Закрыть',
    );

    testWidgets('по умолчанию крестика нет', (tester) async {
      await pumpHost(tester, sent);
      await open(tester);

      expect(find.byIcon(AlgIcons.close), findsNothing);
    });

    testWidgets('крестик закрывает без выбора — null', (tester) async {
      final results = await pumpHost(tester, closable);
      await open(tester);

      await tester.tap(find.byIcon(AlgIcons.close));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsNothing);
      expect(results, <ConfirmDialogAction?>[null]);
    });

    testWidgets('колбэк крестика зовётся, диалог всё равно закрывается', (
      tester,
    ) async {
      var taps = 0;
      final results = await pumpHost(
        tester,
        ConfirmDialog(
          tone: ConfirmDialogTone.account,
          title: 'Нужен аккаунт',
          message: 'Регистрация займёт минуту.',
          actionLabel: 'Создать аккаунт',
          showClose: true,
          onClose: () => taps++,
          closeSemanticsLabel: 'Закрыть',
        ),
      );
      await open(tester);

      await tester.tap(find.byIcon(AlgIcons.close));
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(results, <ConfirmDialogAction?>[null]);
    });

    testWidgets('в правом верхнем углу карточки, тап-зона 48', (tester) async {
      await pumpHost(tester, closable);
      await open(tester);

      final card = tester.getRect(find.byType(ConfirmDialog));
      final close = tester.getRect(find.byType(IconAction));

      expect(close.topRight, card.topRight);
      expect(close.size, const Size.square(AlgShapes.minTouch));
    });

    testWidgets('скрим с крестиком по-прежнему не закрывает', (tester) async {
      final results = await pumpHost(tester, closable);
      await open(tester);

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmDialog), findsOneWidget);
      expect(results, isEmpty);
    });

    testWidgets('скринридер читает подпись крестика', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpHost(tester, closable);
      await open(tester);

      expect(find.bySemanticsLabel('Закрыть'), findsOneWidget);
      handle.dispose();
    });
  });
}
