import 'package:auth/auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../support/pump_auth.dart';

class _SpyPolicyRouter implements PrivacyPolicyRouter {
  int backs = 0;

  @override
  void back(BuildContext context) => backs++;
}

void main() {
  testWidgets('шапка с редакцией и пять разделов каркаса (SPEC §6)', (
    tester,
  ) async {
    await pumpAuth(tester, PrivacyPolicyScreen(router: _SpyPolicyRouter()));

    expect(find.text('Политика конфиденциальности'), findsOneWidget);
    expect(find.text('редакция от 1 октября 2026'), findsOneWidget);
    for (final title in <String>[
      'Какие данные мы получаем',
      'Зачем',
      'Где хранятся',
      'Как удалить',
      'Контакты',
    ]) {
      expect(find.text(title), findsOneWidget);
    }
  });

  testWidgets('«назад» уходит в роутер', (tester) async {
    final router = _SpyPolicyRouter();
    await pumpAuth(tester, PrivacyPolicyScreen(router: router));

    await tester.tap(find.byType(IconCircleButton));

    expect(router.backs, 1);
  });

  testWidgets('360 × 640 и крупный шрифт — без overflow', (tester) async {
    await pumpAuth(
      tester,
      PrivacyPolicyScreen(router: _SpyPolicyRouter()),
      surfaceSize: authNarrowSize,
      textScale: 1.3,
    );

    expect(tester.takeException(), isNull);
  });
}
