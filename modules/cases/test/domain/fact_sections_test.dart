import 'package:alimony_core/alimony_core.dart';
import 'package:cases/domain/fact_sections.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('пустые факты — ни одна секция не заполнена', () {
    for (final kind in FactSectionKind.values) {
      expect(FactSections.isFilled(kind, const Facts()), isFalse);
    }
  });

  test('заполненные секции', () {
    final facts = Facts(
      debtor: const Debtor(fullName: 'Иванов П. А.'),
      children: [Child(fullName: 'Иванов Пётр', birthDate: DateTime(2018))],
      writ: const Writ(type: WritType.courtOrder),
      enforcement: const Enforcement(status: EnforcementStatus.active),
      submissions: [
        Submission(
          templateId: 'req_a',
          submittedAt: DateTime(2026, 9),
          channel: SubmissionChannel.inPerson,
        ),
      ],
    );

    for (final kind in FactSectionKind.values) {
      expect(FactSections.isFilled(kind, facts), isTrue, reason: '$kind');
    }
  });

  test('без производства — «Прошлых подач» нет (D73)', () {
    for (final status in [
      EnforcementStatus.notOpened,
      EnforcementStatus.closed,
    ]) {
      expect(
        FactSections.visible(Facts(enforcement: Enforcement(status: status))),
        isNot(contains(FactSectionKind.submissions)),
      );
    }
    expect(
      FactSections.visible(
        const Facts(enforcement: Enforcement(status: EnforcementStatus.active)),
      ),
      FactSectionKind.values,
    );
    expect(FactSections.visible(const Facts()), FactSectionKind.values);
  });
}
