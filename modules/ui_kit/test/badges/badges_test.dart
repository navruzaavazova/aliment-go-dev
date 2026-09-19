import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('AlgStatusTone — цвета по SPEC §2.1', () {
    const colors = AlgColors.light;

    test('awaitingOtherSide — плотный жёлтый, без границы', () {
      final palette = AlgStatusTone.awaitingOtherSide.paletteOf(colors);

      expect(palette.fill, colors.tertiary);
      expect(palette.foreground, colors.onTertiary);
      expect(palette.border, isNull);
    });

    test('needsUser · done · deadEnd — тинт и граница своей роли', () {
      for (final (AlgStatusTone tone, Color role, Color text)
          in <(AlgStatusTone, Color, Color)>[
            (AlgStatusTone.needsUser, colors.primary, colors.accentText),
            (AlgStatusTone.done, colors.success, colors.success),
            (AlgStatusTone.deadEnd, colors.error, colors.error),
          ]) {
        final palette = tone.paletteOf(colors);

        expect(palette.fill, colors.tintOf(role), reason: tone.name);
        expect(palette.border, colors.borderOf(role), reason: tone.name);
        expect(palette.foreground, text, reason: tone.name);
      }
    });

    test('inProgress — containerHigh и onSurfaceVariant (правило 13)', () {
      final palette = AlgStatusTone.inProgress.paletteOf(colors);

      expect(palette.fill, colors.containerHigh);
      expect(palette.foreground, colors.onSurfaceVariant);
    });

    test('жёлтый — только у awaitingOtherSide', () {
      for (final tone in AlgStatusTone.values) {
        final isYellow = tone.paletteOf(colors).fill == colors.tertiary;

        expect(
          isYellow,
          tone == AlgStatusTone.awaitingOtherSide,
          reason: tone.name,
        );
      }
    });

    test('контраст подписи ≥ 4.5 у всех тонов в обеих темах', () {
      for (final AlgColors theme in <AlgColors>[
        AlgColors.light,
        AlgColors.dark,
      ]) {
        for (final tone in AlgStatusTone.values) {
          final palette = tone.paletteOf(theme);

          for (final Color surface in <Color>[
            theme.background,
            theme.containerLow,
          ]) {
            final fill = Color.alphaBlend(palette.fill, surface);

            expect(
              _contrast(palette.foreground, fill),
              greaterThanOrEqualTo(4.5),
              reason: '${tone.name} на $surface',
            );
          }
        }
      }
    });
  });

  group('StatusPill', () {
    testWidgets('капсит подпись на экране, строку не меняет', (tester) async {
      final handle = tester.ensureSemantics();
      const label = 'Нужны данные';

      await pumpKit(
        tester,
        const StatusPill(label: label, tone: AlgStatusTone.needsUser),
      );

      expect(find.text('НУЖНЫ ДАННЫЕ'), findsOneWidget);
      expect(find.text(label), findsNothing);
      // Скринридер читает исходную подпись, а не капс по буквам.
      expect(find.bySemanticsLabel(label), findsOneWidget);
      handle.dispose();
    });

    testWidgets('высота 24 и 28 по размеру', (tester) async {
      for (final size in StatusPillSize.values) {
        await pumpKit(
          tester,
          Row(
            children: <Widget>[
              StatusPill(label: 'Готов', tone: AlgStatusTone.done, size: size),
            ],
          ),
        );

        expect(tester.getSize(find.byType(StatusPill)).height, size.height);
      }
    });

    testWidgets('крупный шрифт — пилюля растёт, а не обрезает', (tester) async {
      await pumpKit(
        tester,
        const Row(
          children: <Widget>[
            StatusPill(
              label: 'Шаблон готовится',
              tone: AlgStatusTone.inProgress,
            ),
          ],
        ),
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(StatusPill)).height,
        greaterThan(StatusPillSize.s24.height),
      );
    });
  });

  group('WaitBadge', () {
    testWidgets('жёлтая заливка, радиус 6, подпись капсом', (tester) async {
      await pumpKit(
        tester,
        const Row(children: <Widget>[WaitBadge(label: 'Ответ до 12 октября')]),
      );

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: find.byType(WaitBadge),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;

      expect(decoration.color, AlgColors.light.tertiary);
      expect(
        decoration.borderRadius,
        BorderRadius.circular(AlgShapes.radiusBadge),
      );
      expect(find.text('ОТВЕТ ДО 12 ОКТЯБРЯ'), findsOneWidget);
      expect(find.byIcon(AlgIcons.schedule), findsOneWidget);
    });
  });
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();

  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
