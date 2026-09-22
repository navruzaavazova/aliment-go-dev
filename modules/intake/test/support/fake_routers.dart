import 'package:flutter/widgets.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/presentation/shared/intake_dialogs.dart';
import 'package:intake/router/intake_flow_router.dart';
import 'package:intake/router/intake_step_router.dart';

/// Роутеры-регистраторы: запоминают вызовы, никуда не ведут. Диалог
/// показывается по-настоящему — как в реализации навигации.
class FakeIntakeFlowRouter implements IntakeFlowRouter {
  final List<IntakeStep> openedUpTo = <IntakeStep>[];
  int caseGoneShown = 0;
  int leaveCalls = 0;

  @override
  void openSteps(BuildContext context, IntakeStep upTo) => openedUpTo.add(upTo);

  @override
  Future<void> showCaseGone(BuildContext context) async {
    caseGoneShown++;
    await IntakeDialogs.showCaseGone(context);
  }

  @override
  void leaveIntake(BuildContext context) => leaveCalls++;
}

class FakeIntakeStepRouter implements IntakeStepRouter {
  int nextCalls = 0;
  int backCalls = 0;
  final List<(String, String)> situations = <(String, String)>[];

  @override
  void goNext(BuildContext context) => nextCalls++;

  @override
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
  }) => situations.add((caseId, caseTitle));

  @override
  void goBack(BuildContext context) => backCalls++;
}
