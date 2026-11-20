import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  BoxDecoration decorationOf(WidgetTester tester, Type type) =>
      tester
              .widget<DecoratedBox>(
                find
                    .descendant(
                      of: find.byType(type),
                      matching: find.byType(DecoratedBox),
                    )
                    .first,
              )
              .decoration
          as BoxDecoration;

  group('InfoBanner', () {
    testWidgets('нейтральный баннер без границы, остальные — с границей', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const InfoBanner(
          icon: AlgIcons.lock,
          text: 'Контакты откроются после подтверждения',
          tone: BannerTone.neutral,
        ),
      );
      expect(decorationOf(tester, InfoBanner).border, isNull);

      await pumpKit(
        tester,
        const InfoBanner(
          icon: AlgIcons.block,
          text: 'Номер не найден',
          tone: BannerTone.error,
        ),
      );
      expect(decorationOf(tester, InfoBanner).border, isNotNull);
    });

    testWidgets('ожидание рисуется плотным жёлтым', (tester) async {
      await pumpKit(
        tester,
        const InfoBanner(
          icon: AlgIcons.schedule,
          text: 'Ждём подтверждения возврата',
          tone: BannerTone.warning,
        ),
      );

      expect(decorationOf(tester, InfoBanner).color, AlgColors.light.tertiary);
    });
  });

  group('Toast', () {
    testWidgets('фон непрозрачный, смысл несёт граница', (tester) async {
      await pumpKit(
        tester,
        const Toast(
          icon: AlgIcons.checkCircle,
          text: 'Документ сохранён',
          tone: ToastTone.success,
        ),
      );

      final decoration = decorationOf(tester, Toast);

      expect(decoration.color, AlgColors.light.containerLow);
      expect(
        decoration.border?.top.color,
        AlgColors.light.borderOf(AlgColors.light.success),
      );
    });

    testWidgets('скринридер объявляет тост — liveRegion', (tester) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const Toast(
          icon: AlgIcons.cloudOff,
          text: 'Нет соединения. Показываем сохранённые дела.',
        ),
      );

      expect(
        tester.getSemantics(find.byType(Toast)),
        isSemantics(
          isLiveRegion: true,
          label: 'Нет соединения. Показываем сохранённые дела.',
        ),
      );
      handle.dispose();
    });

    testWidgets('тень чёрная в обеих темах, а не свечение', (tester) async {
      await pumpKit(
        tester,
        const Toast(icon: AlgIcons.checkCircle, text: 'Документ сохранён'),
        brightness: Brightness.dark,
      );

      final shadow = decorationOf(tester, Toast).boxShadow?.single;

      expect(shadow?.color, AlgColors.dark.shadow);
      // Тень затемняет, а не светится: канал яркости — нулевой.
      expect(shadow?.color.r, 0);
      expect(shadow?.color.g, 0);
      expect(shadow?.color.b, 0);
    });

    testWidgets('действие нажимается', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        Toast(
          icon: AlgIcons.cloudOff,
          text: 'Нет связи',
          tone: ToastTone.error,
          actionLabel: 'Повторить',
          onAction: () => taps++,
        ),
      );
      await tester.tap(find.text('Повторить'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(ConstrainedBox).last).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('нейтральный тон: обычная линия и приглушённая иконка', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const Toast(icon: AlgIcons.info, text: 'Нажмите ещё раз, чтобы выйти'),
      );

      // У нейтрального сообщения смысла в цвете нет: граница — обычная линия
      // кита, иконка приглушённая, красной плашки на безобидное действие нет.
      expect(
        decorationOf(tester, Toast).border?.top.color,
        AlgColors.light.outline,
      );
      expect(
        tester.widget<Icon>(find.byIcon(AlgIcons.info)).color,
        AlgColors.light.onSurfaceMuted,
      );
    });
  });

  group('Toast.show(context)', () {
    Future<void> pumpHost(WidgetTester tester) => pumpKit(
      tester,
      Builder(
        builder: (context) => AppButton(
          label: 'Показать',
          onTap: () => const Toast(
            icon: AlgIcons.cloudOff,
            text: 'Нет связи',
            tone: ToastTone.error,
          ).show(context),
        ),
      ),
    );

    testWidgets('появляется поверх экрана и сам уходит', (tester) async {
      await pumpHost(tester);

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsOneWidget);
      expect(find.text('Нет связи'), findsOneWidget);

      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsNothing);
    });

    testWidgets('лежит под безопасной зоной с полями экрана', (tester) async {
      await pumpHost(tester);

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byType(Toast));
      expect(rect.left, Toast.sidePadding);
      expect(rect.top, AlgShapes.screenPadding);

      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();
    });

    testWidgets('позиция bottom встаёт над занятым низом экрана', (
      tester,
    ) async {
      const bottomOffset = 57.0;

      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () =>
                const Toast(
                  icon: AlgIcons.info,
                  text: 'Нажмите ещё раз, чтобы выйти',
                ).show(
                  context,
                  position: ToastPosition.bottom,
                  bottomOffset: bottomOffset,
                  duration: const Duration(seconds: 2),
                ),
          ),
        ),
      );

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byType(Toast));
      final screen = tester.getSize(find.byType(MaterialApp));

      expect(rect.left, Toast.sidePadding);
      expect(screen.height - rect.bottom, bottomOffset + Toast.bottomGap);

      // Срок показа — параметр: две секунды, а не общие три.
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsNothing);
    });

    testWidgets('без панели снизу тост считает безопасную зону сам', (
      tester,
    ) async {
      const safeBottom = 34.0;

      // Безопасную зону задаём на уровне окна: тост живёт в корневом
      // `Overlay`, и `MediaQuery` изнутри экрана до него не достаёт.
      tester.view.viewPadding = FakeViewPadding(
        bottom: safeBottom * tester.view.devicePixelRatio,
      );
      addTearDown(tester.view.resetViewPadding);

      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () => const Toast(
              icon: AlgIcons.info,
              text: 'Ссылка скопирована',
            ).show(context, position: ToastPosition.bottom),
          ),
        ),
      );

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      final rect = tester.getRect(find.byType(Toast));
      final screen = tester.getSize(find.byType(MaterialApp));

      expect(screen.height - rect.bottom, safeBottom + Toast.bottomGap);

      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();
    });

    testWidgets('новый тост сменяет предыдущий, а не встаёт рядом', (
      tester,
    ) async {
      await pumpHost(tester);

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsOneWidget);

      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsNothing);
    });

    testWidgets('тап по действию закрывает тост', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () => Toast(
              icon: AlgIcons.cloudOff,
              text: 'Нет связи',
              actionLabel: 'Повторить',
              onAction: () => taps++,
            ).show(context),
          ),
        ),
      );

      await tester.tap(find.text('Показать'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Повторить'));
      await tester.pumpAndSettle();

      expect(taps, 1);
      expect(find.byType(Toast), findsNothing);
    });

    testWidgets('«уменьшить движение» — тост появляется сразу, без движения', (
      tester,
    ) async {
      // Настройка — на уровне платформы: тост живёт в корневом `Overlay`,
      // и `MediaQuery` вокруг кнопки до него не доходит.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpKit(
        tester,
        Builder(
          builder: (context) => AppButton(
            label: 'Показать',
            onTap: () => const Toast(
              icon: AlgIcons.checkCircle,
              text: 'Готово',
            ).show(context),
          ),
        ),
      );

      await tester.tap(find.text('Показать'));
      await tester.pump();

      expect(find.byType(Toast), findsOneWidget);
      // Ни фейда, ни сдвига: с первого кадра тост на месте и непрозрачен.
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.byType(Toast),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        1,
      );

      await tester.pump(Toast.displayDuration);
      await tester.pumpAndSettle();

      expect(find.byType(Toast), findsNothing);
    });
  });

  group('AlertCard', () {
    testWidgets('error: два выхода, обе кнопки работают', (tester) async {
      var primary = 0;
      var secondary = 0;

      await pumpKit(
        tester,
        AlertCard(
          icon: AlgIcons.gavel,
          title: 'Здесь нужен юрист',
          text: 'Ситуация вне правил приложения',
          primaryLabel: 'Найти юриста',
          onPrimary: () => primary++,
          secondaryLabel: 'Изменить факты',
          onSecondary: () => secondary++,
        ),
      );

      await tester.tap(find.text('Найти юриста'));
      await tester.tap(find.text('Изменить факты'));

      expect(primary, 1);
      expect(secondary, 1);
    });
  });

  group('AlertCard — раскладка действий', () {
    Future<void> pumpAlert(WidgetTester tester, {double textScale = 1}) =>
        pumpKit(
          tester,
          AlertCard(
            icon: AlgIcons.gavel,
            title: 'Здесь нужен юрист',
            text: 'Ситуация вне правил приложения',
            primaryLabel: 'Найти юриста',
            onPrimary: () {},
            secondaryLabel: 'Изменить факты',
            onSecondary: () {},
          ),
          textScale: textScale,
        );

    testWidgets('обычный шрифт: кнопки рядом', (tester) async {
      await pumpAlert(tester);

      final primary = tester.getRect(find.text('Найти юриста'));
      final secondary = tester.getRect(find.text('Изменить факты'));

      expect(primary.center.dy, secondary.center.dy);
    });

    testWidgets('крупный шрифт: столбик, подписи не обрезаны', (tester) async {
      await pumpAlert(tester, textScale: 1.3);

      final primary = tester.getRect(find.text('Найти юриста'));
      final secondary = tester.getRect(find.text('Изменить факты'));

      expect(secondary.top, greaterThan(primary.bottom));
      for (final label in <String>['Найти юриста', 'Изменить факты']) {
        final painter = tester.renderObject<RenderParagraph>(find.text(label));
        expect(painter.didExceedMaxLines, isFalse, reason: label);
      }
    });
  });

  group('EmptyState', () {
    testWidgets('заголовок, объяснение и действие', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        EmptyState(
          title: 'Дел пока нет',
          text: 'Опишите ситуацию — составим план и документы.',
          actionLabel: 'Начать дело',
          onAction: () => taps++,
        ),
      );

      expect(find.byIcon(AlgIcons.emptySearch), findsOneWidget);
      await tester.tap(find.text('Начать дело'));

      expect(taps, 1);
    });

    testWidgets('пустой поиск — только заголовок, без кнопки (D60)', (
      tester,
    ) async {
      await pumpKit(tester, const EmptyState(title: 'Ничего не нашли'));

      expect(find.text('Ничего не нашли'), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });
  });

  group('Кнопка без обработчика', () {
    testWidgets('не нажимается', (tester) async {
      await pumpKit(tester, const AppButton(label: 'Далее', onTap: null));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Далее')),
        isSemantics(label: 'Далее', isButton: true, isEnabled: false),
      );
    });
  });

  group('EmptyState и строка списка', () {
    testWidgets('два действия зовут разные колбэки', (tester) async {
      var primary = 0;
      var secondary = 0;

      await pumpKit(
        tester,
        EmptyState(
          illustration: EmptyKind.offline,
          title: 'Не удалось загрузить план',
          text: 'Попробуйте ещё раз через минуту.',
          actionLabel: 'Повторить',
          onAction: () => primary++,
          secondaryLabel: 'Вернуться к делу',
          onSecondary: () => secondary++,
        ),
      );

      await tester.tap(find.text('Повторить'));
      await tester.tap(find.text('Вернуться к делу'));

      expect(<int>[primary, secondary], <int>[1, 1]);
    });

    testWidgets('каждому виду — своя иконка', (tester) async {
      for (final (EmptyKind kind, IconData icon) in <(EmptyKind, IconData)>[
        (EmptyKind.search, AlgIcons.emptySearch),
        (EmptyKind.filters, AlgIcons.emptyFilters),
        (EmptyKind.offline, AlgIcons.emptyOffline),
      ]) {
        await pumpKit(
          tester,
          EmptyState(
            illustration: kind,
            title: 'Пусто',
            text: 'Текст',
            actionLabel: 'Повторить',
            onAction: () {},
          ),
        );

        expect(find.byIcon(icon), findsOneWidget);
      }
    });

    testWidgets('строка списка: действие нажимается в зоне не меньше 48', (
      tester,
    ) async {
      var retries = 0;

      await pumpKit(
        tester,
        InfoBanner(
          icon: AlgIcons.cloudOff,
          text: 'Не удалось загрузить ещё',
          tone: BannerTone.surface,
          actionLabel: 'Повторить',
          onAction: () => retries++,
        ),
      );

      await tester.tap(find.text('Повторить'));
      expect(retries, 1);

      final banner = tester.getSize(find.byType(InfoBanner));
      final action = tester.getSize(
        find
            .ancestor(
              of: find.text('Повторить'),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );

      expect(banner.height, greaterThanOrEqualTo(52));
      expect(action.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    });

    testWidgets('без действия строка списка остаётся без кнопки', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const InfoBanner(
          icon: AlgIcons.cloudOff,
          text: 'Нет соединения',
          tone: BannerTone.surface,
        ),
      );

      expect(find.text('Повторить'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  test('в код попали только нарисованные значения тонов', () {
    expect(ToastTone.values, <ToastTone>[
      ToastTone.success,
      ToastTone.error,
      ToastTone.neutral,
    ]);
    expect(ToastPosition.values, <ToastPosition>[
      ToastPosition.top,
      ToastPosition.bottom,
    ]);
    // neutral — нарисован в пакете AG-0047 (SPEC §10), в ДС тона нет.
    expect(AlertTone.values, <AlertTone>[AlertTone.error, AlertTone.neutral]);
    expect(EmptyKind.values, <EmptyKind>[
      EmptyKind.search,
      EmptyKind.filters,
      EmptyKind.offline,
    ]);
    expect(BannerTone.values, hasLength(5));
  });

  group('Spinner', () {
    testWidgets('размер и цвет — от вызывающего, дорожка прозрачнее', (
      tester,
    ) async {
      const color = Color(0xFF2C55B8);

      await pumpKit(tester, const Spinner(color: color), settle: false);

      expect(tester.getSize(find.byType(Spinner)), const Size.square(18));

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );

      expect(indicator.color, color);
      expect(indicator.backgroundColor?.a, lessThan(1));
    });
  });
}
