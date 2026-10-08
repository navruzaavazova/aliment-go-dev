import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/localization.dart';
import 'package:documents/domain/entities/document_passport.dart';
import 'package:flutter/widgets.dart';
import 'package:ui_kit/ui_kit.dart';

/// Паспорт документа (SPEC AG-0021 §3): Зачем · Адресат · Как подать ·
/// Срок ответа, а пока шаблона нет — «Когда подавать» вместо срока.
/// Пустая строка не рисуется; пустой паспорт — ничего.
///
/// Подан (AG-0022) — вместо срока ответа «Подано» (канал и дата) и «Ответ
/// до» бейджем, если срок посчитан; не посчитан — «Срок ответа», как был.
class DocumentPassportCard extends StatelessWidget {
  const DocumentPassportCard({
    required this.passport,
    required this.isWaiting,
    this.submission,
    this.submissionDue,
    super.key,
  });

  final DocumentPassport passport;

  /// S9-wait: «Когда подавать» вместо срока ответа.
  final bool isWaiting;

  /// Подача по плану — S9-submitted; `null` — не подан.
  final Submission? submission;

  /// «Ответ до» по [submission]; `null` — срок не посчитан.
  final DateTime? submissionDue;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    final purpose = passport.purpose;
    final addressee = _addressee(context, passport.addressee);
    final howToSubmit = passport.howToSubmit;
    final responseTerm = passport.responseTerm;
    final whenToSubmit = passport.whenToSubmit;
    final appLocale = Localizations.localeOf(context);
    final submitted = submission;
    final due = submissionDue;

    final entries = <KeyValueEntry>[
      if (purpose != null)
        KeyValueEntry.text(locale.documentPassportPurpose, purpose),
      if (addressee != null)
        KeyValueEntry.text(locale.documentPassportAddressee, addressee),
      if (howToSubmit != null)
        KeyValueEntry.text(locale.documentPassportHowToSubmit, howToSubmit),
      if (isWaiting && whenToSubmit != null)
        KeyValueEntry.text(locale.documentPassportWhenToSubmit, whenToSubmit),
      if (submitted != null)
        KeyValueEntry.text(
          locale.documentPassportSubmitted,
          _submittedText(locale, submitted, appLocale),
        ),
      if (submitted != null && due != null)
        KeyValueEntry.widget(
          locale.documentPassportResponseDue,
          WaitBadge(label: AppDateFormat.dayMonth(due, appLocale)),
        )
      else if (!isWaiting && responseTerm != null)
        KeyValueEntry.widget(
          locale.documentPassportResponseTerm,
          WaitBadge(label: responseTerm),
        ),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();

    return GlassPanel(child: KeyValueList(entries: entries));
  }

  /// «Лично, 06.10.2026» / «Почтой, 06.10.2026» — дата подачи или отправки.
  static String _submittedText(
    AppLocalizations locale,
    Submission submission,
    Locale appLocale,
  ) {
    final date = AppDateFormat.date(submission.submittedAt, appLocale);

    return submission.channel == SubmissionChannel.post
        ? locale.documentSubmittedPost(date)
        : locale.documentSubmittedInPerson(date);
  }

  /// «Пристав Смирнова А. В., Тверской ОСП»; без пристава — только ОСП.
  static String? _addressee(
    BuildContext context,
    DocumentAddressee? addressee,
  ) {
    final locale = context.locale;
    final bailiff = addressee?.bailiffName;
    final osp = addressee?.ospName;

    return switch ((bailiff, osp)) {
      (final name?, final osp?) => locale.documentAddresseeBailiff(name, osp),
      (final name?, null) => locale.documentAddresseeBailiffOnly(name),
      (null, final osp) => osp,
    };
  }
}
