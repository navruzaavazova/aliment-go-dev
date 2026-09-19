import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

/// Контраст текста по WCAG: мелкий текст ≥ 4.5 : 1.
///
/// Пары — из SPEC §2.1 (тон статуса → заливка и текст) и основные роли
/// текста на поверхностях. Полупрозрачная заливка (тинт) считается поверх
/// подложки, на которой реально лежит: фон экрана и карточка.
void main() {
  for (final (String name, AlgColors colors) in <(String, AlgColors)>[
    ('light', AlgColors.light),
    ('dark', AlgColors.dark),
  ]) {
    group('контраст, $name', () {
      final List<Color> surfaces = <Color>[
        colors.background,
        colors.containerLow,
      ];

      final Map<String, (Color Function(), Color)> pairs =
          <String, (Color Function(), Color)>{
            'awaitingOtherSide: onTertiary на tertiary': (
              () => colors.tertiary,
              colors.onTertiary,
            ),
            'needsUser: accentText на tintPrimary': (
              () => colors.tintOf(colors.primary),
              colors.accentText,
            ),
            'inProgress: onSurfaceVariant на containerHigh': (
              () => colors.containerHigh,
              colors.onSurfaceVariant,
            ),
            'done: success на tintSuccess': (
              () => colors.tintOf(colors.success),
              colors.success,
            ),
            'deadEnd: error на tintError': (
              () => colors.tintOf(colors.error),
              colors.error,
            ),
            'onSurface на поверхности': (
              () => const Color(0x00000000),
              colors.onSurface,
            ),
            'onSurfaceVariant на поверхности': (
              () => const Color(0x00000000),
              colors.onSurfaceVariant,
            ),
            'onSurfaceMuted на поверхности': (
              () => const Color(0x00000000),
              colors.onSurfaceMuted,
            ),
            'accentText на поверхности': (
              () => const Color(0x00000000),
              colors.accentText,
            ),
            'onPrimary на primary': (() => colors.primary, colors.onPrimary),
          };

      for (final MapEntry<String, (Color Function(), Color)> pair
          in pairs.entries) {
        test(pair.key, () {
          for (final Color surface in surfaces) {
            final fill = Color.alphaBlend(pair.value.$1(), surface);

            expect(
              _contrast(pair.value.$2, fill),
              greaterThanOrEqualTo(4.5),
              reason: 'подложка $surface',
            );
          }
        });
      }
    });
  }
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();

  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}
