import 'package:flutter_test/flutter_test.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/presentation/turn_screen.dart';

import '../support/turn_harness.dart';

/// Снимки S6 — только светлая тема (D48), корпус макета 402 × 874.
/// Шиммер скелета снимается на первом кадре: значение контроллера тогда
/// нулевое, и снимок повторяем.
void main() {
  late TurnHarness harness;

  setUp(() async => harness = await TurnHarness.setUp());

  Future<void> expectGolden(String name) => expectLater(
    find.byType(TurnScreen),
    matchesGoldenFile('goldens/turn_$name.png'),
  );

  testWidgets('ожидание — скелет плана', (tester) async {
    await harness.pump(tester);

    await expectGolden('waiting');
  });

  testWidgets('дольше обычного', (tester) async {
    harness.whenPoll(<TurnPollEvent>[TurnHarness.progress(isSlow: true)]);

    await harness.pump(tester);

    await expectGolden('slow');
  });

  testWidgets('ошибка хода', (tester) async {
    harness.whenPoll(<TurnPollEvent>[const TurnConnectionLost()]);

    await harness.pump(tester);

    await expectGolden('error');
  });

  testWidgets('хода нет — один выход', (tester) async {
    harness.whenPoll(<TurnPollEvent>[const TurnMissing()]);

    await harness.pump(tester);

    await expectGolden('error_missing');
  });
}
