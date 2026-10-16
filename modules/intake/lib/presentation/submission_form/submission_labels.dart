import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:intake/domain/submission_rules.dart';
import 'package:reference/reference.dart';

/// Подписи подачи для показа — общие у формы S4.5b и списка S4.5.
abstract final class SubmissionLabels {
  /// Название документа; документа нет в каталоге — `template_id`
  /// с пометкой: подача не теряется.
  static String documentTitle(
    AppLocalizations locale, {
    required String templateId,
    required CatalogItem? item,
  }) => item?.title ?? locale.intakeSubmissionNotInCatalog(templateId);

  /// Строка ответа в форме.
  static String answer(AppLocalizations locale, SubmissionAnswer answer) =>
      switch (answer) {
        (
          response: SubmissionResponse.refusal,
          refusalKind: RefusalKind.unmotivated,
        ) =>
          locale.intakeSubmissionResponseUnmotivated,
        (
          response: SubmissionResponse.refusal,
          refusalKind: RefusalKind.motivated,
        ) =>
          locale.intakeSubmissionResponseMotivated,
        (response: SubmissionResponse.refusal, refusalKind: _) =>
          locale.intakeSubmissionResponseRefusal,
        (response: SubmissionResponse.formalReply, refusalKind: _) =>
          locale.intakeSubmissionResponseFormalReply,
        (response: SubmissionResponse.certificate, refusalKind: _) =>
          locale.intakeSubmissionResponseCertificate,
        (response: SubmissionResponse.notice, refusalKind: _) =>
          locale.intakeSubmissionResponseNotice,
        (response: SubmissionResponse.fulfilled, refusalKind: _) =>
          locale.intakeSubmissionResponseFulfilled,
        // Неизвестного в форме нет — как «нет ответа».
        (response: _, refusalKind: _) => locale.intakeSubmissionResponseNone,
      };

  /// Чип вида документа ответа (D65, D67). `unknown` в форме нет.
  static String docKind(AppLocalizations locale, ResponseDocKind kind) =>
      switch (kind) {
        ResponseDocKind.ruling => locale.intakeSubmissionDocKindRuling,
        ResponseDocKind.other ||
        ResponseDocKind.unknown => locale.intakeSubmissionDocKindOther,
      };

  /// Строка сути ответа — список клиента 🔒 (D65). `unknown` в форме нет.
  static String essence(AppLocalizations locale, ResponseEssence essence) =>
      switch (essence) {
        ResponseEssence.refuseDebtCalc =>
          locale.intakeSubmissionEssenceRefuseDebtCalc,
        ResponseEssence.refuseAccountArrest =>
          locale.intakeSubmissionEssenceRefuseAccountArrest,
        ResponseEssence.refuseSpecialRightLimit =>
          locale.intakeSubmissionEssenceRefuseSpecialRightLimit,
        ResponseEssence.refuseAccountingCheck =>
          locale.intakeSubmissionEssenceRefuseAccountingCheck,
        ResponseEssence.refuseAddressVisit =>
          locale.intakeSubmissionEssenceRefuseAddressVisit,
        ResponseEssence.refuseSearch =>
          locale.intakeSubmissionEssenceRefuseSearch,
        ResponseEssence.refuseAdminLiability =>
          locale.intakeSubmissionEssenceRefuseAdminLiability,
        ResponseEssence.other ||
        ResponseEssence.unknown => locale.intakeSubmissionEssenceOther,
      };
}
