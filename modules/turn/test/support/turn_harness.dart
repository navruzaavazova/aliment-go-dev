import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:turn/di/turn_di_module.dart';
import 'package:turn/domain/entities/turn_poll_event.dart';
import 'package:turn/domain/entities/turn_target.dart';
import 'package:turn/domain/usecases/cancel_turn_use_case.dart';
import 'package:turn/domain/usecases/restart_turn_use_case.dart';
import 'package:turn/domain/usecases/watch_turn_use_case.dart';
import 'package:turn/presentation/bloc/turn_bloc.dart';
import 'package:turn/presentation/turn_screen.dart';
import 'package:turn/router/turn_router.dart';
import 'package:ui_kit/ui_kit.dart';

class MockWatchTurnUseCase extends Mock implements WatchTurnUseCase {}

class MockCancelTurnUseCase extends Mock implements CancelTurnUseCase {}

class MockRestartTurnUseCase extends Mock implements RestartTurnUseCase {}

/// Эталон раскладки пакета дизайна: корпус 402 × 874.
const Size turnSurfaceSize = Size(402, 874);

/// Роутер-регистратор: запоминает выходы, никуда не ведёт.
class FakeTurnRouter implements TurnRouter {
  final List<TurnStatus> results = <TurnStatus>[];

  /// Ходы, по которым открывался результат, — парно с [results].
  final List<String> resultTurnIds = <String>[];
  int caseCalls = 0;

  @override
  void openResult(
    BuildContext context, {
    required String turnId,
    required TurnStatus status,
  }) {
    resultTurnIds.add(turnId);
    results.add(status);
  }

  @override
  void openCase(BuildContext context) => caseCalls++;
}

/// DI ожидания для тестов: use case'ы — моки, блок настоящий.
class TurnTestDiModule extends TurnDiModule {
  const TurnTestDiModule(this.mocks);

  final TurnMocks mocks;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactoryParam<TurnBloc, TurnTarget, void>(
        (target, _) => TurnBloc(
          target: target,
          watchTurn: mocks.watchTurn,
          cancelTurn: mocks.cancelTurn,
          restartTurn: mocks.restartTurn,
        ),
      );
}

/// Use case'ы S6 — один набор на тест.
class TurnMocks {
  final MockWatchTurnUseCase watchTurn = MockWatchTurnUseCase();
  final MockCancelTurnUseCase cancelTurn = MockCancelTurnUseCase();
  final MockRestartTurnUseCase restartTurn = MockRestartTurnUseCase();
}

/// Всё, что нужно виджет-тесту S6. Один экземпляр на тест:
/// `setUp(() async => harness = await TurnHarness.setUp())`.
class TurnHarness {
  TurnHarness._() {
    // По умолчанию ход идёт и ничего не меняется — состояние ожидания.
    whenPoll(<TurnPollEvent>[progress()]);
  }

  static Future<TurnHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(target);
    registerFallbackValue(
      const RestartTurnParams(caseId: caseId, input: message),
    );

    return TurnHarness._();
  }

  static const caseId = 'case-1';
  static const turnId = 'turn-1';
  static const target = TurnTarget(caseId: caseId, turnId: turnId);
  static const message = MessageTurnInput('Пристав бездействует');

  static final DateTime createdAt = DateTime.utc(2026, 9, 19, 10);

  final TurnMocks mocks = TurnMocks();
  final FakeTurnRouter router = FakeTurnRouter();
  late final TurnTestDiModule module = TurnTestDiModule(mocks);

  static Turn turn({TurnStatus status = TurnStatus.processing}) => Turn(
    id: turnId,
    caseId: caseId,
    status: status,
    input: message,
    createdAt: createdAt,
  );

  /// Ход идёт; [isSlow] — порог «дольше обычного» пройден.
  static TurnProgress progress({bool isSlow = false}) => TurnProgress(
    snapshot: TurnSnapshot(turn: turn(), serverNow: createdAt),
    isSlow: isSlow,
  );

  void whenPoll(List<TurnPollEvent> events) =>
      when(() => mocks.watchTurn(any()))
          .thenAnswer((_) => Stream<TurnPollEvent>.fromIterable(events));

  /// S6 в корпусе макета: безопасная зона 58 · 34.
  Future<void> pump(
    WidgetTester tester, {
    double textScale = 1,
    Size surfaceSize = turnSurfaceSize,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = surfaceSize;
    addTearDown(tester.view.reset);
    const padding = EdgeInsets.only(top: 58, bottom: 34);

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AlgTheme.light(),
        locale: const Locale('ru'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: padding,
            viewPadding: padding,
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: TurnScreen(target: target, router: router, module: module),
      ),
    );
    // Шиммер скелета крутится всегда — `pumpAndSettle` не дождётся конца,
    // поэтому кадры прокручиваются вручную: первый строит дерево, второй
    // показывает первое событие поллинга.
    for (var frame = 0; frame < 2; frame++) {
      await tester.pump();
    }
  }
}
