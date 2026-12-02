import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/situation_hints_of.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:plan/plan.dart';
import 'package:reference/reference.dart';
import 'package:situation/situation.dart';

/// Выходы с S8. К делу — со сменой стека на `[список дел, дело]`: на S6
/// и S7 закончившегося хода не возвращаются (AG-0015). S5 — поверх S8:
/// «назад» с S5 возвращает на план, а ход с S5 сам схлопывает стек (D58).
///
/// S9 — поверх S8, назад с флагом изменений (D61). «Как найти юриста» —
/// заглушка: куда вести — ⏳ Q40.
///
/// S8 в архиве (D72) — поверх S10: «Назад» снимает её, «К текущему
/// плану» заменяет её текущей S8. Хода у архива нет ([turnId] `null`):
/// S9 и «Мои подачи» оттуда не открываются.
///
/// S8 поверх S10 ([overHistory]: ТЕКУЩАЯ и «К текущему плану») — «назад»
/// и «к делу» снимают её: под ней журнал, а не S6 закончившегося хода
/// (ревью AG-0033).
class PlanRouterImpl implements PlanRouter {
  const PlanRouterImpl({
    required this.caseId,
    required this.turnId,
    this.overHistory = false,
  });

  final String caseId;

  /// Ход плана — S9 и «Мои подачи» открывают с ним выходы «в плане»;
  /// `null` — S8 в архиве.
  final String? turnId;

  /// S8 открыта поверх журнала S10.
  final bool overHistory;

  @override
  void openCase(BuildContext context) {
    if (overHistory) {
      back(context);

      return;
    }

    unawaited(
      context.router.root.replaceAll(<PageRouteInfo>[
        const CasesRoute(),
        CaseHubRoute(caseId: caseId),
      ]),
    );
  }

  /// `pop`, а не `maybePop`: у S8 `PopScope(canPop: false)`, и `maybePop`
  /// снова отдал бы «назад» экрану — петля.
  @override
  void back(BuildContext context) => context.router.pop();

  @override
  void openCurrentPlan(BuildContext context, {required String turnId}) =>
      unawaited(
        context.router.replace(
          PlanRoute(caseId: caseId, turnId: turnId, overHistory: true),
        ),
      );

  /// S5 поверх S8 — со всех трёх входов, в том числе со стопа (D58).
  @override
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? disputedAssumption,
    EnforcementStatus? enforcementStatus,
  }) => unawaited(
    context.router.root.push(
      SituationRoute(
        args: SituationArgs.existing(
          caseId: caseId,
          caseTitle: caseTitle,
          disputedAssumption: disputedAssumption,
          hints: situationHintsOf(enforcementStatus),
        ),
      ),
    ),
  );

  @override
  Future<bool> openDocument(
    BuildContext context, {
    required String templateId,
    int? stepNumber,
    String? stepTitle,
    Deadline? deadline,
    DateTime? planCreatedAt,
  }) async =>
      await context.router.push<bool>(
        DocumentRoute(
          caseId: caseId,
          templateId: templateId,
          stepNumber: stepNumber,
          stepTitle: stepTitle,
          deadline: deadline,
          planCreatedAt: planCreatedAt,
          turnId: turnId,
        ),
      ) ??
      false;

  /// «Пришёл ответ» (D73): правка подачи поверх S8, фокус — на ответе.
  /// Сохранили или удалили — `true`: план перечитать.
  @override
  Future<bool> editSubmission(
    BuildContext context, {
    required Submission submission,
    required CatalogItem item,
  }) async =>
      await context.router.push<SubmissionFormResult>(
        SubmissionFormRoute(
          args: SubmissionFormArgs.editInCase(
            caseId: caseId,
            submission: submission,
            item: item,
            focus: SubmissionFormFocus.response,
          ),
        ),
      ) !=
      null;

  /// Диалог смены статуса D73 — тот же, что на шаге 1 анкеты (D84).
  @override
  Future<bool> confirmStatusChange(BuildContext context) =>
      IntakeDialogs.confirmStatusChange(context);

  /// Анкета готового дела поверх S8 (D84). Корневой роутер, как у S5:
  /// анкета — роут верхнего уровня. Завершается, когда анкету закрыли —
  /// «назад» с шага 1 или стек сменил ход с S5.
  @override
  Future<void> openCaseIntake(
    BuildContext context, {
    required String caseTitle,
    required EnforcementStatus status,
  }) => context.router.root.push<void>(
    IntakeFlowRoute(
      target: IntakeCaseEdit(
        caseId: caseId,
        caseTitle: caseTitle,
        status: status,
      ),
    ),
  );

  /// «Мои подачи» поверх S8 (AG-0023); `true` — план перечитать.
  @override
  Future<bool> openSubmissions(
    BuildContext context, {
    required String caseTitle,
  }) async =>
      await context.router.push<bool>(
        MySubmissionsRoute(
          caseId: caseId,
          caseTitle: caseTitle,
          turnId: turnId,
        ),
      ) ??
      false;

  /// S7 блока поверх S8, как S5 (D58, D74).
  @override
  void openBlock(
    BuildContext context, {
    required String blockId,
    bool isRestart = false,
    List<String> ask = const [],
  }) => unawaited(
    context.router.root.push(
      BlockQuestionsRoute(
        caseId: caseId,
        blockId: blockId,
        isRestart: isRestart,
        ask: ask,
      ),
    ),
  );

  @override
  void updateBlock(
    BuildContext context, {
    required String blockId,
    required String replyKey,
  }) => unawaited(
    context.router.root.push(
      BlockQuestionsRoute(caseId: caseId, blockId: blockId, replyKey: replyKey),
    ),
  );
}
