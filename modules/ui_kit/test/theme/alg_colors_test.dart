import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('AlgColors', () {
    test('lerp(t: 1) даёт вторую тему целиком', () {
      // Ловит поле, забытое в lerp: у light и dark значения разные,
      // и недокопированное поле оставит на месте светлое.
      expect(AlgColors.light.lerp(AlgColors.dark, 1), AlgColors.dark);
    });

    test('lerp(t: 0) оставляет исходную тему', () {
      expect(AlgColors.light.lerp(AlgColors.dark, 0), AlgColors.light);
    });

    test('lerp(null) оставляет исходную тему', () {
      expect(AlgColors.light.lerp(null, 0.5), AlgColors.light);
    });

    test('lerp посередине смешивает и цвета, и шкалу тинтов', () {
      final middle = AlgColors.light.lerp(AlgColors.dark, 0.5);

      expect(middle, isNot(AlgColors.light));
      expect(middle, isNot(AlgColors.dark));
      expect(middle.tint, closeTo(0.12, 0.0001));
      expect(middle.neutralBorder, closeTo(0.14, 0.0001));
    });

    test('copyWith без аргументов не меняет ничего', () {
      // Ловит поле, забытое в copyWith: оно вернулось бы из светлой темы.
      expect(AlgColors.dark.copyWith(), AlgColors.dark);
    });

    test('copyWith меняет только переданное поле', () {
      const replacement = Color(0xFF00FF00);
      final changed = AlgColors.light.copyWith(primary: replacement);

      expect(changed.primary, replacement);
      expect(changed.background, AlgColors.light.background);
      expect(changed, isNot(AlgColors.light));
    });

    test('шкала тинтов: три ступени поверх цветной роли', () {
      const colors = AlgColors.light;

      expect(colors.tintOf(colors.primary).a, closeTo(colors.tint, 0.0001));
      expect(colors.tintHiOf(colors.primary).a, closeTo(colors.tintHi, 0.0001));
      expect(
        colors.borderOf(colors.error).a,
        closeTo(colors.tintBorder, 0.0001),
      );
    });

    test('нейтральная шкала считается от чёрного в light и белого в dark', () {
      expect(AlgColors.light.neutral, const Color(0xFF000000));
      expect(AlgColors.dark.neutral, const Color(0xFFFFFFFF));
      expect(
        AlgColors.light.neutralTintFill.a,
        closeTo(AlgColors.light.neutralTint, 0.0001),
      );
      expect(
        AlgColors.dark.neutralBorderColor.a,
        closeTo(AlgColors.dark.neutralBorder, 0.0001),
      );
    });

    test('тень — затемнение, а не свечение, в обеих темах', () {
      for (final AlgColors colors in <AlgColors>[
        AlgColors.light,
        AlgColors.dark,
      ]) {
        expect(colors.shadow.r, 0);
        expect(colors.shadow.g, 0);
        expect(colors.shadow.b, 0);
        expect(colors.shadow.a, lessThan(1));
      }

      // В тёмной теме тень плотнее: под ней меньше контраста с фоном.
      expect(AlgColors.dark.shadow.a, greaterThan(AlgColors.light.shadow.a));
    });

    test('тень шита — затемнение по числам кита', () {
      expect(AlgColors.light.sheetShadow.a, closeTo(0.18, 0.005));
      expect(AlgColors.dark.sheetShadow.a, closeTo(0.5, 0.005));

      for (final AlgColors colors in <AlgColors>[
        AlgColors.light,
        AlgColors.dark,
      ]) {
        expect(colors.sheetShadow.r, 0);
        expect(colors.sheetShadow.g, 0);
        expect(colors.sheetShadow.b, 0);
      }
    });

    test('скрим в тёмной теме плотнее', () {
      // Разница между фоном экрана и поверхностью в тёмной теме меньше,
      // и слабый скрим перестаёт их разделять.
      expect(AlgColors.dark.scrim.a, greaterThan(AlgColors.light.scrim.a));
    });

    test('темы различаются', () {
      expect(AlgColors.light, isNot(AlgColors.dark));
    });
  });
}
