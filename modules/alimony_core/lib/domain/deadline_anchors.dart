import 'package:alimony_core/models/enums/deadline_from.dart';
import 'package:equatable/equatable.dart';

/// Даты отсчёта сроков из ответов спецблоков (D83, D89) — для
/// `DeadlineResolver.resolve`.
///
/// Ветку `facts.blocks` ядро не разбирает (D74): даты достаёт вызывающий
/// из сырых фактов дела (`CaseDeadlineAnchors` в `case_data`). Каждая —
/// только при ответе «Да» с датой; иначе `null`, срок от неё не считается.
class DeadlineAnchors extends Equatable {
  const DeadlineAnchors({
    this.lastReply,
    this.arrestImposed,
    this.appraisalDone,
    this.rulingReceived,
  });

  /// Последний ответ пристава — `blocks.admin_claim.last_reply` (q22_3),
  /// срок административного иска.
  final DateTime? lastReply;

  /// Наложение ареста — `blocks.arrest_sale.arrest_imposed` (q12_7).
  final DateTime? arrestImposed;

  /// Оценка — `blocks.arrest_sale.appraisal_done` (q12_8).
  final DateTime? appraisalDone;

  /// Новое определение по КоАП — `blocks.koap_5_35_1.ruling_received`
  /// (q15_3).
  final DateTime? rulingReceived;

  /// Дата отсчёта для [from]; у отсчётов не из ответов блока — `null`.
  DateTime? of(DeadlineFrom from) => switch (from) {
    DeadlineFrom.lastReply => lastReply,
    DeadlineFrom.arrestImposed => arrestImposed,
    DeadlineFrom.appraisalDone => appraisalDone,
    DeadlineFrom.rulingReceived => rulingReceived,
    DeadlineFrom.delivery ||
    DeadlineFrom.refusal ||
    DeadlineFrom.writReceived ||
    DeadlineFrom.unknown => null,
  };

  @override
  List<Object?> get props => [
    lastReply,
    arrestImposed,
    appraisalDone,
    rulingReceived,
  ];
}
