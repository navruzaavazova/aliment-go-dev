import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text)).style?.color;

  group('TextLink', () {
    testWidgets('нажимается, текст — accentText', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        TextLink(label: 'Забыли пароль?', onTap: () => taps++),
      );
      await tester.tap(find.text('Забыли пароль?'));

      expect(taps, 1);
      expect(colorOf(tester, 'Забыли пароль?'), AlgColors.light.accentText);
    });

    testWidgets('зона нажатия 48 в высоту, ширина — по тексту', (tester) async {
      await pumpKit(tester, TextLink(label: 'Забыли пароль?', onTap: () {}));

      final link = tester.getSize(find.byType(TextLink));
      final text = tester.getSize(find.text('Забыли пароль?'));

      expect(link.height, AlgShapes.minTouch);
      expect(link.width, text.width);
    });

    testWidgets('короткая подпись всё равно даёт зону 48 × 48', (tester) async {
      await pumpKit(tester, TextLink(label: 'Ок', onTap: () {}));

      expect(
        tester.getSize(find.byType(TextLink)),
        const Size.square(AlgShapes.minTouch),
      );
    });

    testWidgets('в высокой строке не растягивается по высоте', (tester) async {
      await pumpKit(
        tester,
        SizedBox(
          height: 120,
          child: Row(
            children: <Widget>[TextLink(label: 'Забыли пароль?', onTap: () {})],
          ),
        ),
      );

      expect(tester.getSize(find.byType(TextLink)).height, AlgShapes.minTouch);
    });

    testWidgets('выключенная: не нажимается, приглушена, скринридер знает', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        const TextLink(label: 'Отправить код повторно', onTap: null),
      );
      await tester.tap(find.text('Отправить код повторно'));

      expect(
        colorOf(tester, 'Отправить код повторно'),
        AlgColors.light.onSurfaceDisabled,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Отправить код повторно')),
        isSemantics(
          label: 'Отправить код повторно',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });

    testWidgets('caption — кегль подписи диалога', (tester) async {
      await pumpKit(
        tester,
        TextLink(
          label: 'Вернуться ко входу',
          onTap: () {},
          size: TextLinkSize.caption,
        ),
      );

      expect(
        tester.widget<Text>(find.text('Вернуться ко входу')).style?.fontSize,
        AlgTypography.caption.fontSize,
      );
    });
  });

  group('TextLink с иконкой', () {
    testWidgets('иконка перед подписью, цветом ссылки, нажимается вся', (
      tester,
    ) async {
      var taps = 0;
      await pumpKit(
        tester,
        TextLink(
          label: 'Проверить в реестре розыска',
          icon: AlgIcons.openInNew,
          onTap: () => taps++,
        ),
      );
      final icon = tester.widget<Icon>(find.byIcon(AlgIcons.openInNew));
      final label = tester.widget<Text>(
        find.text('Проверить в реестре розыска'),
      );

      expect(icon.color, label.style?.color);
      expect(
        tester.getRect(find.byIcon(AlgIcons.openInNew)).right,
        lessThan(tester.getRect(find.text('Проверить в реестре розыска')).left),
      );
      expect(
        tester.getSize(find.byType(TextLink)).height,
        greaterThanOrEqualTo(AlgShapes.minTouch),
      );

      await tester.tap(find.byIcon(AlgIcons.openInNew));
      expect(taps, 1);
    });

    testWidgets('без иконки — только текст', (tester) async {
      await pumpKit(tester, TextLink(label: 'Забыли пароль?', onTap: () {}));

      expect(find.byType(Icon), findsNothing);
    });
  });

  group('LinkedText', () {
    const text = 'Уже есть аккаунт? Войти';

    /// Куски текста с их стилями — листья дерева спанов: `Text.rich`
    /// заворачивает переданный спан ещё в один, с общим стилем.
    List<TextSpan> spansOf(WidgetTester tester) {
      final rich = tester.widget<RichText>(
        find.descendant(
          of: find.byType(LinkedText),
          matching: find.byType(RichText),
        ),
      );
      final spans = <TextSpan>[];

      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text != null) spans.add(span);

        return true;
      });

      return spans;
    }

    testWidgets('ссылка выделена accentText, остальное приглушено', (
      tester,
    ) async {
      await pumpKit(
        tester,
        LinkedText(text: text, link: 'Войти', onTap: () {}),
      );

      final spans = spansOf(tester);
      final link = spans.firstWhere((span) => span.text == 'Войти');

      expect(link.style?.color, AlgColors.light.accentText);
      expect(spans.first.text, 'Уже есть аккаунт? ');
    });

    testWidgets('нажимается вся строка, зона не меньше 48', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        LinkedText(text: text, link: 'Войти', onTap: () => taps++),
      );
      final rect = tester.getRect(find.byType(LinkedText));
      // Нажатие не на ссылку, а по краю зоны над текстом.
      await tester.tapAt(Offset(rect.left + 4, rect.top + 2));

      expect(taps, 1);
      expect(rect.height, greaterThanOrEqualTo(AlgShapes.minTouch));
    });

    testWidgets('ссылки в тексте нет — строка без выделения, нажатие есть', (
      tester,
    ) async {
      var taps = 0;

      await pumpKit(
        tester,
        LinkedText(text: text, link: 'Войдите', onTap: () => taps++),
      );
      await tester.tap(find.text(text));

      expect(taps, 1);
      expect(colorOf(tester, text), AlgColors.light.onSurfaceMuted);
    });

    testWidgets('скринридер читает строку целиком одной кнопкой', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();

      await pumpKit(
        tester,
        LinkedText(text: text, link: 'Войти', onTap: () {}),
      );

      expect(
        tester.getSemantics(find.byType(LinkedText)),
        isSemantics(label: text, isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });
  });
}
