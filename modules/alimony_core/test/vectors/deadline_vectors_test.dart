import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

import '../support/contract_paths.dart';

/// Эталонные векторы сроков `contract/vectors/deadlines.json` — общие
/// с бэкендом (AG-0055, D87): даты на S8 считает клиент, сроки подач
/// и `next_action` — сервер, и расчёты не должны разойтись. Сравнение —
/// в JSON-форме вектора: ISO-даты и `null`.
void main() {
  final calendar = WorkingDayCalendar.ru();
  final resolver = DeadlineResolver(calendar);
  final document = readContractJson('vectors/deadlines.json')! as Map;
  final vectors = (document['vectors'] as List).cast<Map<String, dynamic>>();

  test('векторы всех трёх видов, id не повторяются', () {
    expect(vectors.map((vector) => vector['kind']).toSet(), {
      'working_days',
      'deadline',
      'writ_initiation',
    });
    expect(
      vectors.map((vector) => vector['id']).toSet(),
      hasLength(vectors.length),
    );
  });

  for (final vector in vectors) {
    final input = vector['input'] as Map<String, dynamic>;

    test('${vector['id']} — ${vector['note']}', () {
      final actual = switch (vector['kind']) {
        'working_days' => _iso(
          calendar.addWorkingDays(
            DateTime.parse(input['from'] as String),
            input['days'] as int,
          ),
        ),
        'deadline' => _iso(
          resolver.resolve(
            Deadline.fromJson(input['deadline'] as Map<String, dynamic>),
            Facts.fromJson(input['facts'] as Map<String, dynamic>),
            anchors: DeadlineAnchors(
              lastReply: _date(input['last_reply_at']),
              arrestImposed: _date(input['arrest_imposed_at']),
              appraisalDone: _date(input['appraisal_done_at']),
              rulingReceived: _date(input['ruling_received_at']),
            ),
          ),
        ),
        'writ_initiation' => _writInitiation(
          WritInitiationDeadline.of(
            Facts.fromJson(input['facts'] as Map<String, dynamic>),
            calendar,
            today: DateTime.parse(input['today'] as String),
          ),
        ),
        final kind => fail('Неизвестный вид вектора: $kind'),
      };

      expect(actual, vector['expected']);
    });
  }
}

DateTime? _date(Object? json) =>
    json == null ? null : DateTime.parse(json as String);

String? _iso(DateTime? date) =>
    date == null ? null : DateOnlyJson.formatDate(date);

Map<String, Object>? _writInitiation(
  ({DateTime dueAt, bool isExpired})? result,
) => result == null
    ? null
    : {'due_at': _iso(result.dueAt)!, 'expired': result.isExpired};
