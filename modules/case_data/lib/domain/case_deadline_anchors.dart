import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/raw_facts.dart';

/// Даты отсчёта сроков из ответов спецблоков в сырых фактах дела
/// (D83, D89) — чистая функция для S8 (`PlanGrouping`) и S3 (`CaseHubBuilder`).
///
/// Ветку `facts.blocks` ядро не разбирает (D74), поэтому даты берутся
/// из [RawFacts] — ответы `FollowUpAnswer` с датой под «Да»:
/// - `blocks.admin_claim.last_reply` — последний ответ пристава (q22_3,
///   срок административного иска);
/// - `blocks.arrest_sale.arrest_imposed`, `.appraisal_done` — наложение
///   ареста и оценка (q12_7, q12_8, сроки жалоб «Ареста»);
/// - `blocks.koap_5_35_1.ruling_received` — новое определение по КоАП
///   (q15_3, жалоба в райсуд в конце Пути Б).
///
/// Дата есть только при `status: yes`; `no`, `unknown`, пустая или кривая
/// дата, не отвечено — `null`: срок от неё не считается. Оценка — только
/// при аресте «Да», как `show_if` у q12_8: старая дата оценки после «Арест —
/// Нет» срока не даёт (так же `writ_received` — только при `writ_sent`).
///
/// Когда `Facts` начнёт разбирать `blocks`, функция переезжает в ядро.
abstract final class CaseDeadlineAnchors {
  static const String lastReplyPath = 'blocks.admin_claim.last_reply';
  static const String arrestImposedPath = 'blocks.arrest_sale.arrest_imposed';
  static const String appraisalDonePath = 'blocks.arrest_sale.appraisal_done';
  static const String rulingReceivedPath = 'blocks.koap_5_35_1.ruling_received';

  static DeadlineAnchors of(RawFacts facts) => DeadlineAnchors(
    lastReply: dateOf(facts, lastReplyPath),
    arrestImposed: dateOf(facts, arrestImposedPath),
    appraisalDone: _isYes(facts, arrestImposedPath)
        ? dateOf(facts, appraisalDonePath)
        : null,
    rulingReceived: dateOf(facts, rulingReceivedPath),
  );

  static bool _isYes(RawFacts facts, String path) => switch (facts.at(path)) {
    FactPresent(:final Map<String, Object?> value) => value['status'] == 'yes',
    _ => false,
  };

  /// Дата ответа «Да» по пути [path] — календарный день без времени.
  static DateTime? dateOf(RawFacts facts, String path) {
    final answer = switch (facts.at(path)) {
      FactPresent(:final Map<String, Object?> value) => value,
      _ => null,
    };
    if (answer == null || answer['status'] != 'yes') return null;

    final raw = answer['date'];
    final parsed = raw is String ? DateTime.tryParse(raw) : null;

    // Календарная дата: время и зона не нужны — день 0 отсчёта.
    return parsed == null
        ? null
        : DateTime(parsed.year, parsed.month, parsed.day);
  }
}
