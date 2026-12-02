import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

Facts _facts({bool? writSent = true, DateTime? receivedAt}) => Facts(
  enforcement: Enforcement(
    status: EnforcementStatus.notOpened,
    writSent: writSent,
    writReceivedAt: receivedAt,
  ),
);

void main() {
  final calendar = WorkingDayCalendar.ru();
  // Пт 02.10.2026 → шестой рабочий день — Пн 12.10.
  final receivedAt = DateTime(2026, 10, 2);
  final dueAt = DateTime(2026, 10, 12);

  group('WritInitiationDeadline (AG-0034, D73)', () {
    test('в срок — дата и не истёк', () {
      final result = WritInitiationDeadline.of(
        _facts(receivedAt: receivedAt),
        calendar,
        today: DateTime(2026, 10, 7, 15),
      );

      expect(result?.dueAt, dueAt);
      expect(result?.isExpired, isFalse);
    });

    test('в день срока — ещё не истёк, время дня не влияет', () {
      final result = WritInitiationDeadline.of(
        _facts(receivedAt: receivedAt),
        calendar,
        today: DateTime(2026, 10, 12, 23, 59),
      );

      expect(result?.isExpired, isFalse);
    });

    test('на следующий день после срока — истёк', () {
      final result = WritInitiationDeadline.of(
        _facts(receivedAt: receivedAt),
        calendar,
        today: DateTime(2026, 10, 13),
      );

      expect(result?.dueAt, dueAt);
      expect(result?.isExpired, isTrue);
    });

    test('лист не направляли, нет даты или ветки — null', () {
      final today = DateTime(2026, 10, 13);

      expect(
        WritInitiationDeadline.of(
          _facts(writSent: false, receivedAt: receivedAt),
          calendar,
          today: today,
        ),
        isNull,
      );
      expect(
        WritInitiationDeadline.of(
          _facts(writSent: null, receivedAt: receivedAt),
          calendar,
          today: today,
        ),
        isNull,
      );
      expect(
        WritInitiationDeadline.of(_facts(), calendar, today: today),
        isNull,
      );
      expect(
        WritInitiationDeadline.of(const Facts(), calendar, today: today),
        isNull,
      );
    });

    test('срок вне календаря — null', () {
      expect(
        WritInitiationDeadline.of(
          _facts(receivedAt: DateTime(2027, 12, 27)),
          calendar,
          today: DateTime(2027, 12, 28),
        ),
        isNull,
      );
    });
  });
}
