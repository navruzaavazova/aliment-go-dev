import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

import '../support/pump_kit.dart';

/// Проверка обвязки, а не вёрстки: шрифты кита и иконки должны попадать
/// в снимок. Если снимок поедет на квадраты — сломан `flutter_test_config.dart`,
/// и все остальные goldens кита бессмысленны.
void main() {
  testWidgets('шрифты и иконки поднимаются в тестах', (tester) async {
    await pumpKit(
      tester,
      const _FontSpecimen(),
      surfaceSize: const Size(360, 320),
    );

    await expectLater(
      find.byType(_FontSpecimen),
      matchesGoldenFile('goldens/fonts_smoke.png'),
    );
  });
}

class _FontSpecimen extends StatelessWidget {
  const _FontSpecimen();

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text('Взыскание алиментов', style: AlgTypography.display),
      Text('320 000 ₽ · 5 из 16', style: AlgTypography.metric),
      Text('Заявление о розыске должника', style: AlgTypography.rowStrong),
      Text(
        'Ответ до 12 октября, ОСП Центрального района',
        style: AlgTypography.body,
      ),
      Text('ЖДЁМ ОТВЕТ', style: AlgTypography.caps),
      const Row(
        children: <Widget>[
          Icon(AlgIcons.checkCircle, fill: 1),
          Icon(AlgIcons.checkCircle),
          Icon(AlgIcons.schedule),
          Icon(AlgIcons.editNote),
          Icon(AlgIcons.gavel),
        ],
      ),
    ],
  );
}
