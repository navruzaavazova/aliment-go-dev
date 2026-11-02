import 'package:common_base/di.dart';
import 'package:common_base/localization.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/di/situation_di_module.dart';
import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/presentation/bloc/situation_bloc.dart';
import 'package:situation/presentation/situation_args.dart';
import 'package:situation/presentation/situation_dialogs.dart';
import 'package:situation/presentation/situation_screen.dart';
import 'package:situation/router/situation_router.dart';
import 'package:ui_kit/ui_kit.dart';

import 'situation_mocks.dart';

/// Эталон раскладки пакета дизайна: корпус 402 × 874.
const Size situationSurfaceSize = Size(402, 874);

/// Роутер-регистратор: запоминает вызовы, никуда не ведёт. Стену показывает
/// по-настоящему — как реализация навигации.
class FakeSituationRouter implements SituationRouter {
  int backCalls = 0;
  final List<String> openedCases = <String>[];
  final List<(String, String)> turns = <(String, String)>[];
  final List<AccountWallChoice?> wallChoices = <AccountWallChoice?>[];

  @override
  void goBack(BuildContext context) => backCalls++;

  @override
  void openCase(BuildContext context, {required String caseId}) =>
      openedCases.add(caseId);

  @override
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  }) => turns.add((caseId, turnId));

  @override
  Future<AccountWallChoice?> showAccountWall(BuildContext context) async {
    final choice = await SituationDialogs.showAccountWall(context);
    wallChoices.add(choice);

    return choice;
  }
}

/// DI ситуации для тестов: use case'ы — моки, блок настоящий.
class SituationTestDiModule extends SituationDiModule {
  const SituationTestDiModule(this.mocks);

  final SituationMocks mocks;

  @override
  void initModule(GetIt getIt) =>
      getIt.registerFactoryParam<SituationBloc, SituationArgs, void>(
        (args, _) => SituationBloc(
          args: args,
          readDraft: mocks.readDraft,
          saveDraft: mocks.saveDraft,
          attachDraft: mocks.attachDraft,
          submit: mocks.submit,
          pendingCase: mocks.pendingCase,
        ),
      );
}

/// Всё, что нужно виджет-тесту S5. Один экземпляр на тест:
/// `setUp(() async => harness = await SituationHarness.setUp())`.
class SituationHarness {
  SituationHarness._() {
    when(() => mocks.readDraft(any())).thenAnswer(
      (_) async => const Result<AppFailure, SituationDraft?>.success(null),
    );
    when(() => mocks.saveDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
    when(() => mocks.attachDraft(any()))
        .thenAnswer((_) async => const Result<AppFailure, void>.success(null));
  }

  static Future<SituationHarness> setUp() async {
    await GetIt.instance.reset();
    BaseDiModule.resetLaunchedScopes();
    registerFallbackValue(
      const SituationInput(caseId: caseId, text: '', hints: {}),
    );
    registerFallbackValue('');

    return SituationHarness._();
  }

  static const caseId = 'case-1';
  static const caseTitle = 'Иванов П. А.';

  final SituationMocks mocks = SituationMocks();
  final FakeSituationRouter router = FakeSituationRouter();
  late final SituationTestDiModule module = SituationTestDiModule(mocks);

  /// S5 в корпусе макета: безопасная зона 58 · 34, [keyboard] — высота
  /// открытой клавиатуры. [isPending] — S5 после анкеты без дела (D51);
  /// [disputedAssumption] — «Это не так» на S8 (D58).
  Future<void> pump(
    WidgetTester tester, {
    bool isPending = false,
    String caseTitle = caseTitle,
    String? disputedAssumption,
    SituationHintSet hints = SituationHintSet.withoutStatus,
    double textScale = 1,
    Size surfaceSize = situationSurfaceSize,
    double keyboard = 0,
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
            // При открытой клавиатуре системной зоны снизу нет.
            padding: keyboard > 0 ? padding.copyWith(bottom: 0) : padding,
            viewPadding: padding,
            viewInsets: EdgeInsets.only(bottom: keyboard),
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: navigator ?? const SizedBox.shrink(),
        ),
        home: SituationScreen(
          args: isPending
              ? SituationArgs.pending(hints: hints)
              : SituationArgs.existing(
                  caseId: caseId,
                  caseTitle: caseTitle,
                  disputedAssumption: disputedAssumption,
                  hints: hints,
                ),
          router: router,
          module: module,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}
