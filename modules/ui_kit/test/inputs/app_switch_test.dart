import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

void main() {
  group('AppSwitch', () {
    testWidgets('нажатие переключает значение', (tester) async {
      bool? changed;

      await pumpKit(
        tester,
        AppSwitch(value: false, onChanged: (value) => changed = value),
      );
      await tester.tap(find.byType(AppSwitch));

      expect(changed, isTrue);
      expect(
        tester.getSize(find.byType(AppSwitch)),
        const Size(AppSwitch.width, AppSwitch.height),
      );
    });

    testWidgets('недоступный не переключается', (tester) async {
      var changes = 0;

      await pumpKit(
        tester,
        AppSwitch(value: true, onChanged: (_) => changes++, isEnabled: false),
      );
      await tester.tap(find.byType(AppSwitch));

      expect(changes, 0);
    });
  });
}
