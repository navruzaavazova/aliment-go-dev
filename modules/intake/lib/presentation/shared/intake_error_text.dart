import 'package:common_base/localization.dart';
import 'package:intake/presentation/shared/intake_error.dart';

/// Текст ошибки для показа. Отдельно от [IntakeError]: блоки о словаре
/// не знают, текст берёт вид.
extension IntakeErrorText on IntakeError {
  String textOf(AppLocalizations locale) => switch (this) {
    IntakeError.fullNameMissing => locale.intakeErrorFullNameMissing,
    IntakeError.correspondenceAddressMissing =>
      locale.intakeErrorCorrespondenceAddressMissing,
    IntakeError.neededForHeader => locale.intakeErrorNeededForHeader,
    IntakeError.dateNeededForHeader => locale.intakeErrorDateNeededForHeader,
    IntakeError.dateInvalid => locale.intakeErrorDateInvalid,
    IntakeError.dateInFuture => locale.intakeErrorDateInFuture,
    IntakeError.childBirthDateMissing =>
      locale.intakeErrorChildBirthDateMissing,
    IntakeError.childBirthDateInFuture =>
      locale.intakeErrorChildBirthDateInFuture,
    IntakeError.noChildren => locale.intakeErrorNoChildren,
    IntakeError.sizeMissing => locale.intakeErrorSizeMissing,
    IntakeError.amountNotNumber => locale.intakeErrorAmountNotNumber,
    IntakeError.debtAmountRequired => locale.intakeErrorDebtAmountRequired,
    IntakeError.periodFromMissing => locale.intakeErrorPeriodFromMissing,
    IntakeError.periodToMissing => locale.intakeErrorPeriodToMissing,
    IntakeError.periodOrder => locale.intakeErrorPeriodOrder,
    IntakeError.submittedAtMissing => locale.intakeErrorSubmittedAtMissing,
    IntakeError.deliveredBeforeSent => locale.intakeErrorDeliveredBeforeSent,
    IntakeError.responseBeforeDelivered =>
      locale.intakeErrorResponseBeforeDelivered,
    IntakeError.responseAtMissing => locale.intakeErrorResponseAtMissing,
    IntakeError.responseMissing => locale.intakeErrorResponseMissing,
    IntakeError.refusalKindMissing => locale.intakeErrorRefusalKindMissing,
    IntakeError.submittedBeforePlan => locale.intakeErrorSubmittedBeforePlan,
    IntakeError.statusMissing => locale.intakeErrorStatusMissing,
    IntakeError.writSentMissing => locale.intakeErrorWritSentMissing,
    IntakeError.writChannelMissing => locale.intakeErrorWritChannelMissing,
    IntakeError.regionMissing => locale.intakeErrorRegionMissing,
    IntakeError.trackingNumberMissing =>
      locale.intakeErrorTrackingNumberMissing,
    IntakeError.trackingNumberInvalid =>
      locale.intakeErrorTrackingNumberInvalid,
    IntakeError.rejected => locale.intakeErrorRejected,
  };
}
