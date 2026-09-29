import 'package:flutter/widgets.dart';
import 'package:intake/presentation/shared/intake_dialogs.dart';
import 'package:intake/router/intake_flow_router.dart';

/// Роутер-регистратор: запоминает вызовы, никуда не ведёт. Диалог
/// показывается по-настоящему — как в реализации навигации.
class FakeIntakeFlowRouter implements IntakeFlowRouter {
  int situationCalls = 0;
  int closeCalls = 0;
  int caseGoneShown = 0;
  int leaveCalls = 0;

  @override
  void openSituation(BuildContext context) => situationCalls++;

  @override
  void close(BuildContext context) => closeCalls++;

  @override
  Future<void> showCaseGone(BuildContext context) async {
    caseGoneShown++;
    await IntakeDialogs.showCaseGone(context);
  }

  @override
  void leaveToCases(BuildContext context) => leaveCalls++;
}
