import 'package:common_base/localization.dart';
import 'package:intake/presentation/flow/bloc/intake_flow_bloc.dart';

/// Подпись липкой кнопки оболочки.
extension IntakeActionLabel on IntakeAction {
  String labelOf(AppLocalizations locale) => switch (this) {
    IntakeAction.next => locale.intakeNext,
    IntakeAction.toSituationEmpty => locale.intakeSubmissionsSkip,
    IntakeAction.toSituation => locale.intakeSubmissionsToSituation,
  };
}
