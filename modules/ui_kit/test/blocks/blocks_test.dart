import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('StickyActionBar', () {
    /// [safeBottom] — системная зона снизу; [keyboard] — высота клавиатуры.
    /// Под клавиатурой системной зоны нет: `padding` обнуляется, а
    /// `viewPadding` остаётся — ровно так, как их отдаёт платформа.
    Future<double> bottomInset(
      WidgetTester tester,
      double safeBottom, {
      double keyboard = 0,
    }) async {
      final ratio = tester.view.devicePixelRatio;
      tester.view.viewPadding = FakeViewPadding(bottom: safeBottom * ratio);
      tester.view.padding = FakeViewPadding(
        bottom: keyboard > 0 ? 0 : safeBottom * ratio,
      );
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard * ratio);
      addTearDown(tester.view.resetViewPadding);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewInsets);

      await pumpKit(
        tester,
        StickyActionBar(
          action: AppButton(
            label: 'Разобрать ситуацию',
            onTap: () {},
            variant: ButtonVariant.primaryGlow,
          ),
        ),
        padding: EdgeInsets.zero,
      );

      final bar = tester.getRect(find.byType(StickyActionBar));
      final button = tester.getRect(find.byType(AppButton));

      return bar.bottom - button.bottom;
    }

    testWidgets('низ — системный отступ плюс собственный 12', (tester) async {
      expect(
        await bottomInset(tester, 34),
        34 + AlgLayout.stickyBarPadding.bottom,
      );
    });

    testWidgets('без системного отступа — только собственный', (tester) async {
      expect(await bottomInset(tester, 0), AlgLayout.stickyBarPadding.bottom);
    });

    testWidgets('над клавиатурой — только собственный, без полосы 34', (
      tester,
    ) async {
      expect(
        await bottomInset(tester, 34, keyboard: 300),
        AlgLayout.stickyBarPadding.bottom,
      );
    });

    testWidgets('необратимое действие — destructive lg54 без соседа (D71)', (
      tester,
    ) async {
      await pumpKit(
        tester,
        StickyActionBar(
          action: AppButton(
            label: 'Удалить навсегда',
            onTap: () {},
            variant: ButtonVariant.destructive,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Удалить навсегда'), findsOneWidget);
    });

    testWidgets('подсказка под кнопкой, сопровождение слева', (tester) async {
      var main = 0;
      var companion = 0;

      await pumpKit(
        tester,
        StickyActionBar(
          companion: AppButton(
            label: 'Поделиться',
            onTap: () => companion++,
            variant: ButtonVariant.secondary,
          ),
          action: AppButton(
            label: 'Скачать .docx',
            onTap: () => main++,
            variant: ButtonVariant.primaryGlow,
          ),
          caption: 'Имена и адреса в модель не уходят',
        ),
      );

      final share = tester.getRect(find.text('Поделиться'));
      final download = tester.getRect(find.text('Скачать .docx'));
      final caption = tester.getRect(
        find.text('Имена и адреса в модель не уходят'),
      );

      expect(share.center.dx, lessThan(download.center.dx));
      expect(caption.top, greaterThan(download.bottom));

      await tester.tap(find.text('Поделиться'));
      await tester.tap(find.text('Скачать .docx'));
      expect(<int>[companion, main], <int>[1, 1]);
    });
  });

  group('ButtonPair в StickyActionBar', () {
    Widget bar() => StickyActionBar(
      companion: AppButton(
        label: 'Поделиться',
        onTap: () {},
        variant: ButtonVariant.secondary,
      ),
      action: AppButton(
        label: 'Скачать .docx',
        onTap: () {},
        variant: ButtonVariant.primaryGlow,
      ),
    );

    testWidgets('крупный шрифт: столбик, главное сверху, без обрезки', (
      tester,
    ) async {
      await pumpKit(tester, bar(), textScale: 1.3);

      final share = tester.getRect(find.text('Поделиться'));
      final download = tester.getRect(find.text('Скачать .docx'));

      expect(download.bottom, lessThan(share.top));
      for (final label in <String>['Поделиться', 'Скачать .docx']) {
        expect(
          tester
              .renderObject<RenderParagraph>(find.text(label))
              .didExceedMaxLines,
          isFalse,
          reason: label,
        );
      }
    });
  });

  group('StickyActionBar — инвариант SPEC', () {
    testWidgets('главное действие не primaryGlow lg54 — ошибка сборки', (
      tester,
    ) async {
      await pumpKit(
        tester,
        StickyActionBar(
          action: AppButton(label: 'Далее', onTap: () {}),
        ),
      );

      expect(tester.takeException(), isAssertionError);
    });
  });

  group('SectionCaps', () {
    testWidgets('капс и счётчик через точку, скринридер — исходная строка', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpKit(tester, const SectionCaps(title: 'Сейчас', count: 2));

      expect(find.text('СЕЙЧАС · 2'), findsOneWidget);
      expect(find.bySemanticsLabel('Сейчас · 2'), findsOneWidget);
      handle.dispose();
    });
  });

  group('LinkRow', () {
    testWidgets('нажимается целиком, высота ≥ 48', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        LinkRow(title: 'Документы', meta: '3 документа', onTap: () => taps++),
      );
      await tester.tap(find.text('3 документа'));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(LinkRow)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('muted уводит подпись из акцента', (tester) async {
      await pumpKit(
        tester,
        Column(
          children: <Widget>[
            LinkRow(title: 'Документы', onTap: () {}),
            LinkRow(title: 'История', onTap: () {}, muted: true),
          ],
        ),
      );

      Color? colorOf(String text) =>
          tester.widget<Text>(find.text(text)).style?.color;

      expect(colorOf('Документы'), AlgColors.light.accentText);
      expect(colorOf('История'), AlgColors.light.onSurfaceVariant);
    });

    testWidgets('360 × 640, крупный шрифт, удвоенная строка — без overflow', (
      tester,
    ) async {
      await pumpKit(
        tester,
        LinkRow(
          title: 'Жалоба на бездействие судебного пристава-исполнителя ' * 2,
          meta: 'Нужны данные · 3 поля ' * 2,
          onTap: () {},
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('KeyValueList', () {
    testWidgets('значение не шире 62 % строки', (tester) async {
      await pumpKit(
        tester,
        const KeyValueList(
          entries: <KeyValueEntry>[
            KeyValueEntry.text(
              'Куда',
              'Отдел судебных приставов Центрального района города Москвы',
            ),
          ],
        ),
        padding: EdgeInsets.zero,
        surfaceSize: const Size(360, 640),
      );

      final list = tester.getRect(find.byType(KeyValueList));
      final value = tester.getRect(
        find.textContaining('Отдел судебных приставов'),
      );

      // Строка без полей 14 по бокам — от неё и считаются 62 %.
      expect(value.width, lessThanOrEqualTo((list.width - 28) * 0.62 + 0.5));
    });

    testWidgets('значение-виджет — WaitBadge вместо текста', (tester) async {
      await pumpKit(
        tester,
        const KeyValueList(
          entries: <KeyValueEntry>[
            KeyValueEntry.widget(
              'Срок ответа',
              WaitBadge(label: 'Ответ до 12 октября'),
            ),
          ],
        ),
      );

      expect(find.byType(WaitBadge), findsOneWidget);
    });

    testWidgets('линии только между строками', (tester) async {
      await pumpKit(
        tester,
        const KeyValueList(
          entries: <KeyValueEntry>[
            KeyValueEntry.text('Куда', 'ОСП'),
            KeyValueEntry.text('Как', 'Лично'),
            KeyValueEntry.text('Срок', '10 дней'),
          ],
        ),
      );

      expect(
        find.descendant(
          of: find.byType(KeyValueList),
          matching: find.byType(ColoredBox),
        ),
        findsNWidgets(2),
      );
    });

    testWidgets('360 × 640, крупный шрифт, удвоенная строка — без overflow', (
      tester,
    ) async {
      await pumpKit(
        tester,
        KeyValueList(
          entries: <KeyValueEntry>[
            KeyValueEntry.text(
              'Куда подавать заявление ' * 2,
              'ОСП Центрального района города Москвы ' * 2,
            ),
          ],
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('MetricStrip', () {
    testWidgets('между метриками волосяные линии', (tester) async {
      await pumpKit(
        tester,
        const MetricStrip(
          items: <MetricItem>[
            MetricItem(value: '320 000 ₽', label: 'долг'),
            MetricItem(value: '5 из 16', label: 'рабочих дней'),
            MetricItem(value: '—', label: 'подано'),
          ],
        ),
      );

      expect(
        find.descendant(
          of: find.byType(MetricStrip),
          matching: find.byType(ColoredBox),
        ),
        findsNWidgets(2),
      );
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('крупный шрифт: число одной строкой, ужимается', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const MetricStrip(
          items: <MetricItem>[
            MetricItem(value: '320 000 ₽', label: 'долг'),
            MetricItem(value: '5 из 16', label: 'рабочих дней'),
            MetricItem(value: '3', label: 'документа'),
          ],
        ),
        surfaceSize: const Size(360, 640),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
      expect(tester.widget<Text>(find.text('320 000 ₽')).maxLines, 1);
      expect(
        find.ancestor(
          of: find.text('320 000 ₽'),
          matching: find.byType(FittedBox),
        ),
        findsOneWidget,
      );
    });

    testWidgets('акцент — цветом accentText', (tester) async {
      await pumpKit(
        tester,
        const MetricStrip(
          items: <MetricItem>[
            MetricItem(value: '320 000 ₽', label: 'долг', isAccent: true),
            MetricItem(value: '3', label: 'документа'),
          ],
        ),
      );

      expect(
        tester.widget<Text>(find.text('320 000 ₽')).style?.color,
        AlgColors.light.accentText,
      );
      expect(
        tester.widget<Text>(find.text('3')).style?.color,
        AlgColors.light.onSurface,
      );
    });

    testWidgets('две акцентные метрики — ошибка сборки', (tester) async {
      await pumpKit(
        tester,
        const MetricStrip(
          items: <MetricItem>[
            MetricItem(value: '1', label: 'а', isAccent: true),
            MetricItem(value: '2', label: 'б', isAccent: true),
          ],
        ),
      );

      expect(tester.takeException(), isAssertionError);
    });

    testWidgets('одна метрика — ошибка сборки', (tester) async {
      await pumpKit(
        tester,
        const MetricStrip(
          items: <MetricItem>[MetricItem(value: '1', label: 'а')],
        ),
      );

      expect(tester.takeException(), isAssertionError);
    });
  });

  group('StickyActionBar — подпись со ссылкой', () {
    Widget bar({VoidCallback? onCaptionTap}) => StickyActionBar(
      action: AppButton(
        label: 'Создать аккаунт',
        onTap: () {},
        variant: ButtonVariant.primaryGlow,
      ),
      caption: 'Уже есть аккаунт? Войти',
      captionLink: 'Войти',
      onCaptionTap: onCaptionTap,
    );

    testWidgets('нажимается вся строка, зона не меньше 48', (tester) async {
      var taps = 0;

      await pumpKit(tester, bar(onCaptionTap: () => taps++));
      await tester.tap(find.byType(LinkedText));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(LinkedText)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );
    });

    testWidgets('без обработчика подпись — обычный текст', (tester) async {
      await pumpKit(tester, bar());

      expect(find.byType(LinkedText), findsNothing);
      expect(find.text('Уже есть аккаунт? Войти'), findsOneWidget);
    });
  });
}
