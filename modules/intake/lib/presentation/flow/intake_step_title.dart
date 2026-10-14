import 'package:common_base/localization.dart';
import 'package:intake/domain/entities/intake_step.dart';

/// Заголовок шапки шага.
extension IntakeStepTitle on IntakeStep {
  String titleOf(AppLocalizations locale) => switch (this) {
    IntakeStep.parties => locale.intakePartiesTitle,
    IntakeStep.children => locale.intakeChildrenTitle,
    IntakeStep.writ => locale.intakeWritTitle,
    IntakeStep.enforcement => locale.intakeEnforcementTitle,
    IntakeStep.debtor => locale.intakeDebtorTitle,
    IntakeStep.submissions => locale.intakeSubmissionsTitle,
  };
}
