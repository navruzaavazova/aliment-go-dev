import 'package:case_data/case_data.dart';

/// Дата последнего ответа пристава для срока административного иска
/// (`Deadline.from: last_reply`, AG-0047, D83) — чистая функция.
///
/// Ветку `facts.blocks` ядро не разбирает (D74), поэтому дата берётся
/// из сырых фактов дела: `blocks.admin_claim.last_reply` — ответ на q22_3
/// (`FollowUpAnswer`). Дата есть только при `status: yes` («Ответ получен»);
/// `no` («бездействие» — сроков нет), `unknown`, пустая или кривая дата,
/// не отвечено — `null`: срок на экране не считается.
///
/// Когда `Facts` начнёт разбирать `blocks`, функция переезжает в ядро.
abstract final class PlanLastReply {
  static const String path = 'blocks.admin_claim.last_reply';

  static DateTime? dateOf(RawFacts facts) {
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
