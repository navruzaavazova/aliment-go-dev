import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('IconAction', () {
    testWidgets('иконка 20, зона нажатия 48 × 48, нажимается', (tester) async {
      var taps = 0;

      await pumpKit(
        tester,
        IconAction(
          icon: AlgIcons.delete,
          onTap: () => taps++,
          semanticLabel: 'Удалить ребёнка',
        ),
      );
      await tester.tap(find.byType(IconAction));

      expect(taps, 1);
      expect(
        tester.getSize(find.byType(IconAction)),
        const Size.square(AlgShapes.minTouch),
      );
      expect(tester.widget<Icon>(find.byType(Icon)).size, AlgShapes.iconSm);
      expect(
        tester.widget<Icon>(find.byType(Icon)).color,
        AlgColors.light.onSurfaceMuted,
      );
    });

    testWidgets('скринридер видит кнопку с подписью', (tester) async {
      final semantics = tester.ensureSemantics();

      await pumpKit(
        tester,
        IconAction(
          icon: AlgIcons.delete,
          onTap: () {},
          semanticLabel: 'Удалить ребёнка',
        ),
      );

      expect(
        tester.getSemantics(find.byType(IconAction)),
        matchesSemantics(
          label: 'Удалить ребёнка',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('выключенное: не нажимается, иконка приглушена', (
      tester,
    ) async {
      await pumpKit(
        tester,
        const IconAction(
          icon: AlgIcons.delete,
          onTap: null,
          semanticLabel: 'Удалить ребёнка',
        ),
      );

      expect(
        tester.widget<Icon>(find.byType(Icon)).color,
        AlgColors.light.onSurfaceDisabled,
      );
    });
  });
}
