import 'package:auto_route/auto_route.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';

/// Роут шага анкеты во вложенном стеке `/intake`.
PageRouteInfo intakeStepRoute(IntakeStep step) => switch (step) {
  IntakeStep.parties => const IntakePartiesRoute(),
  IntakeStep.children => const IntakeChildrenRoute(),
  IntakeStep.writ => const IntakeWritRoute(),
  IntakeStep.enforcement => const IntakeEnforcementRoute(),
  IntakeStep.submissions => const IntakeSubmissionsRoute(),
};
