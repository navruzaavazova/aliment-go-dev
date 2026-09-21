import 'package:common_base/di.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/presentation/flow/intake_flow_screen.dart';
import 'package:mocktail/mocktail.dart';

import '../../support/fake_routers.dart';
import '../../support/intake_mocks.dart';
import '../../support/intake_test_module.dart';
import '../../support/pump_intake.dart';

void main() {
  late IntakeMocks mocks;
  late FakeIntakeFlowRouter router;

  setUpAll(() => registerFallbackValue(const EmptyUseCaseParams()));

  setUp(() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    mocks = IntakeMocks();
    router = FakeIntakeFlowRouter();
    when(() => mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, IntakeDraft?>.success(
        IntakeDraft(step: IntakeStep.enforcement),
      ),
    );
    when(() => mocks.syncDraft(any()))
        .thenAnswer((_) async => const Result.success(SyncDeferred()));
  });

  Future<void> pumpFlow(WidgetTester tester) => pumpIntake(
    tester,
    IntakeFlowScreen(
      router: router,
      module: IntakeTestDiModule(mocks),
      child: const SizedBox.expand(),
    ),
  );

  testWidgets('вход открывает шаги до того, где человек остановился', (
    tester,
  ) async {
    await pumpFlow(tester);
    await tester.pump();

    expect(router.openedUpTo, <IntakeStep>[IntakeStep.enforcement]);
  });

  testWidgets('дело удалено: диалог, «Понятно» — выход из анкеты', (
    tester,
  ) async {
    await pumpFlow(tester);
    await tester.pump();

    mocks.syncService.emit(const SyncCaseGone());
    await tester.pumpAndSettle();

    expect(find.text('Дело удалено'), findsOneWidget);
    expect(
      find.text(
        'Его удалили на другом устройстве. '
        'Заполненные данные анкеты не сохранились.',
      ),
      findsOneWidget,
    );
    expect(router.leaveCalls, 0);

    await tester.tap(find.text('Понятно'));
    await tester.pumpAndSettle();

    expect(router.caseGoneShown, 1);
    expect(router.leaveCalls, 1);
  });

  testWidgets('уход с экрана — повтор отправки на выходе', (tester) async {
    await pumpFlow(tester);
    await tester.pump();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    verify(() => mocks.syncDraft(any())).called(2);
  });
}
