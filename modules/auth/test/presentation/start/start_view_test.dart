import 'package:auth/domain/entities/start_target.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/auth_harness.dart';

void main() {
  late AuthHarness harness;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() async => harness = await AuthHarness.setUp());
  tearDown(() => harness.dispose());

  for (final (StartTarget target, String route) in <(StartTarget, String)>[
    (StartTarget.disclaimer, 'disclaimer'),
    (StartTarget.home, 'home'),
    (
      const StartSessionExpired(email: 'm.ivanova@mail.ru'),
      'expired:m.ivanova@mail.ru',
    ),
  ]) {
    testWidgets('старт ведёт по решению: $route', (tester) async {
      when(() => harness.mocks.resolveStartTarget(any()))
          .thenAnswer((_) async => Result.success(target));

      await harness.pumpStart(tester);
      await tester.pumpAndSettle();

      expect(harness.startRouter.calls, <String>[route]);
    });
  }
}
