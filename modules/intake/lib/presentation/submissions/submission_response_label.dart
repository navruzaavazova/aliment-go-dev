import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:common_base/utils.dart';
import 'package:ui_kit/ui_kit.dart';

/// Пилюля ответа в строке S4.5 (s45-list-spec §4, SPEC AG-0019 §4).
///
/// Подписи — словарём в ARB, капс делает `StatusPill`. Кроме «нет ответа»
/// к подписи добавляется дата ответа через « · ». ОТКАЗ, ОПРЕДЕЛЕНИЕ
/// и ВЫПОЛНЕНО в словаре статусов ещё нет (⏳ Q23).
extension SubmissionResponseLabel on Submission {
  AlgStatusTone get responseTone => switch (response) {
    SubmissionResponse.formalReply ||
    SubmissionResponse.refusal ||
    SubmissionResponse.certificate ||
    SubmissionResponse.notice => AlgStatusTone.deadEnd,
    SubmissionResponse.fulfilled => AlgStatusTone.done,
    SubmissionResponse.none ||
    SubmissionResponse.unknown => AlgStatusTone.inProgress,
  };

  String responseLabel(AppLocalizations locale) {
    final label = switch ((response, refusalKind)) {
      (SubmissionResponse.formalReply, _) =>
        locale.intakeSubmissionPillFormalReply,
      (SubmissionResponse.refusal, RefusalKind.motivated) =>
        locale.intakeSubmissionPillMotivated,
      (SubmissionResponse.refusal, _) => locale.intakeSubmissionPillRefusal,
      (SubmissionResponse.certificate, _) =>
        locale.intakeSubmissionPillCertificate,
      (SubmissionResponse.notice, _) => locale.intakeSubmissionPillNotice,
      (SubmissionResponse.fulfilled, _) => locale.intakeSubmissionPillFulfilled,
      (_, _) => null,
    };
    final date = responseAt;

    return switch ((label, date)) {
      (final String label, final DateTime date) =>
        locale.intakeSubmissionPillWithDate(label, DateInput.format(date)),
      (final String label, null) => label,
      (null, _) => locale.intakeSubmissionPillNone,
    };
  }

  /// «Подано лично 01.06.2024» · «Почтой 14.08.2024» (дата отправки).
  String channelLabel(AppLocalizations locale) {
    final date = DateInput.format(submittedAt);

    return channel == SubmissionChannel.post
        ? locale.intakeSubmissionRowPost(date)
        : locale.intakeSubmissionRowInPerson(date);
  }
}
