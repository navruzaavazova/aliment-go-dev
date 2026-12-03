import 'package:equatable/equatable.dart';

/// Подпись срока на форме S4.5b (SPEC AG-0023 §6.1): дата, число дней
/// и вид — от него текст и под каким полем подпись.
class SubmissionDueCaption extends Equatable {
  const SubmissionDueCaption({
    required this.date,
    required this.days,
    required this.kind,
  });

  final DateTime date;
  final int days;
  final SubmissionDueCaptionKind kind;

  /// Срок жалобы — под «Дата ответа», срок ответа — под датой вручения.
  bool get isUnderResponse =>
      kind == SubmissionDueCaptionKind.appeal ||
      kind == SubmissionDueCaptionKind.courtAppeal;

  @override
  List<Object?> get props => [date, days, kind];
}

/// Вид подписи срока.
enum SubmissionDueCaptionKind {
  /// «Ответ ждём до D — N рабочих дней.»
  response,

  /// «Решение ждём до D — N суток.» (157 УК)
  decision,

  /// «Жалобу — до D, N рабочих дней с вручения копии.»
  appeal,

  /// «Жалобу в суд — до D, N суток с вручения копии.»
  courtAppeal,
}
