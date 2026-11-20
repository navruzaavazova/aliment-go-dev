import 'dart:async';

import 'package:alimony_core/alimony_core.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/situation_hints_of.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:situation/situation.dart';

/// Переходы анкеты. Шаги анкета меняет сама (D55) — здесь выходы, выбор
/// региона шага 4 (AG-0024) и подачи шага 5 (AG-0019).
///
/// [target] — цель анкеты (D84): после анкеты готового дела S5 открывается
/// по делу (`SituationArgs.existing`), а не по черновику устройства.
class IntakeFlowRouterImpl implements IntakeFlowRouter {
  const IntakeFlowRouterImpl({this.target = IntakeTarget.newCase});

  final IntakeTarget target;

  /// Ситуация поверх анкеты: анкета жива, «назад» с ситуации вернёт
  /// на последний шаг. Готовое дело — S5 по делу: патч уже ушёл, ход
  /// с S5 сам схлопнет стек (D58).
  @override
  void openSituation(
    BuildContext context, {
    required EnforcementStatus? status,
  }) => unawaited(
    context.router.push(
      SituationRoute(
        args: switch (target) {
          IntakeCaseEdit(:final caseId, :final caseTitle) =>
            SituationArgs.existing(
              caseId: caseId,
              caseTitle: caseTitle,
              hints: situationHintsOf(status),
            ),
          IntakeNewCase() => SituationArgs.pending(
            hints: situationHintsOf(status),
          ),
        },
      ),
    ),
  );

  /// `pop`, а не `maybePop`: на шагах после первого у анкеты
  /// `PopScope(canPop: false)` — «назад» там ведёт на предыдущий шаг,
  /// и `maybePop` вместо закрытия вернул бы анкету на шаг назад (ревью
  /// AG-0048, `409 case_archived` патча правки). Как `PlanRouterImpl.back`.
  @override
  void close(BuildContext context) => context.router.pop();

  @override
  Future<void> showCaseGone(BuildContext context) =>
      IntakeDialogs.showCaseGone(context);

  @override
  Future<bool> confirmStatusChange(BuildContext context) =>
      IntakeDialogs.confirmStatusChange(context);

  @override
  Future<bool> confirmWritAnswerChange(BuildContext context) =>
      IntakeDialogs.confirmWritAnswerChange(context);

  /// Список дел лежит под анкетой всегда (S1.4, S2): `navigate` снимает
  /// анкету и всё, что над ней, включая ситуацию.
  @override
  void leaveToCases(BuildContext context) =>
      unawaited(context.router.root.navigate(const CasesRoute()));

  /// Выбор документа без текущего: он сам откроет форму и закроется с её
  /// итогом.
  @override
  Future<SubmissionFormResult?> addSubmission(BuildContext context) => context
      .router
      .push<SubmissionFormResult>(SubmissionDocumentPickerRoute());

  @override
  Future<SubmissionFormResult?> editSubmission(
    BuildContext context,
    SubmissionFormArgs args,
  ) => context.router.push<SubmissionFormResult>(
    SubmissionFormRoute(args: args),
  );

  @override
  Future<String?> pickRegion(BuildContext context, {String? currentCode}) =>
      context.router.push<String>(RegionPickerRoute(currentCode: currentCode));
}
