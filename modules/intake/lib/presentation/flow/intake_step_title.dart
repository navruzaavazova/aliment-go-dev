import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:intake/domain/entities/intake_step.dart';

/// Заголовок шапки шага. S4.4 при «не возбуждено» — «Подача листа» (D73).
extension IntakeStepTitle on IntakeStep {
  String titleOf(AppLocalizations locale, {EnforcementStatus? status}) =>
      switch (this) {
        IntakeStep.status => locale.intakeStatusTitle,
        IntakeStep.parties => locale.intakePartiesTitle,
        IntakeStep.children => locale.intakeChildrenTitle,
        IntakeStep.writ => locale.intakeWritTitle,
        IntakeStep.enforcement when status == EnforcementStatus.notOpened =>
          locale.intakeWritDeliveryTitle,
        IntakeStep.enforcement => locale.intakeEnforcementTitle,
        IntakeStep.debtor => locale.intakeDebtorTitle,
        IntakeStep.submissions => locale.intakeSubmissionsTitle,
      };
}
