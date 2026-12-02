import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

const _templateId = 'req_ip_status_info';

const _workingDays = Deadline(
  kind: DeadlineKind.workingDays,
  value: 16,
  from: DeadlineFrom.delivery,
  submissionTemplateId: _templateId,
);

Submission _submission({
  DateTime? submittedAt,
  DateTime? deliveredAt,
  SubmissionResponse response = SubmissionResponse.none,
  DateTime? responseAt,
  String templateId = _templateId,
}) => Submission(
  templateId: templateId,
  submittedAt: submittedAt ?? DateTime(2026, 9),
  channel: SubmissionChannel.inPerson,
  deliveredAt: deliveredAt,
  response: response,
  responseAt: responseAt,
);

void main() {
  final resolver = DeadlineResolver(WorkingDayCalendar.ru());

  group('DeadlineResolver', () {
    test('от вручения — N-й рабочий день после delivered_at', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );

      expect(resolver.resolve(_workingDays, facts), DateTime(2026, 9, 25));
    });

    test('без submission_template_id — null', () {
      const deadline = Deadline(
        kind: DeadlineKind.workingDays,
        value: 16,
        from: DeadlineFrom.delivery,
      );
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );

      expect(resolver.resolve(deadline, facts), isNull);
    });

    test('подачи с таким template_id нет — null', () {
      final facts = Facts(
        submissions: [
          _submission(
            templateId: 'pet_travel_ban',
            deliveredAt: DateTime(2026, 9, 3),
          ),
        ],
      );

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('нет delivered_at — null', () {
      final facts = Facts(submissions: [_submission()]);

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('несколько подач — берётся самая свежая по submitted_at', () {
      final facts = Facts(
        submissions: [
          _submission(
            submittedAt: DateTime(2026, 9, 10),
            deliveredAt: DateTime(2026, 9, 10),
          ),
          _submission(
            submittedAt: DateTime(2026, 8),
            deliveredAt: DateTime(2026, 8, 3),
          ),
        ],
      );

      // 10.09 (чт) + 16 рабочих = 02.10 (пт).
      expect(resolver.resolve(_workingDays, facts), DateTime(2026, 10, 2));
    });

    test('from: refusal — от response_at, если ответ — отказ', () {
      const deadline = Deadline(
        kind: DeadlineKind.workingDays,
        value: 10,
        from: DeadlineFrom.refusal,
        submissionTemplateId: _templateId,
      );
      final refused = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.refusal,
            responseAt: DateTime(2026, 9, 18),
          ),
        ],
      );
      final replied = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.formalReply,
            responseAt: DateTime(2026, 9, 18),
          ),
        ],
      );
      final refusedNoDate = Facts(
        submissions: [
          _submission(
            deliveredAt: DateTime(2026, 9),
            response: SubmissionResponse.refusal,
          ),
        ],
      );

      // 18.09 (пт) + 10 рабочих = 02.10 (пт).
      expect(resolver.resolve(deadline, refused), DateTime(2026, 10, 2));
      expect(resolver.resolve(deadline, replied), isNull);
      expect(resolver.resolve(deadline, refusedNoDate), isNull);
    });

    test('calendar_days — сутки без календаря', () {
      const deadline = Deadline(
        kind: DeadlineKind.calendarDays,
        value: 10,
        from: DeadlineFrom.delivery,
        submissionTemplateId: _templateId,
      );
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 12, 28))],
      );

      expect(resolver.resolve(deadline, facts), DateTime(2027, 1, 7));
    });

    test('дата вне календаря — null', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2027, 12, 20))],
      );

      expect(resolver.resolve(_workingDays, facts), isNull);
    });

    test('неизвестные kind или from — null', () {
      final facts = Facts(
        submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
      );
      const unknownKind = Deadline(
        kind: DeadlineKind.unknown,
        value: 16,
        from: DeadlineFrom.delivery,
        submissionTemplateId: _templateId,
      );
      const unknownFrom = Deadline(
        kind: DeadlineKind.workingDays,
        value: 16,
        from: DeadlineFrom.unknown,
        submissionTemplateId: _templateId,
      );

      expect(resolver.resolve(unknownKind, facts), isNull);
      expect(resolver.resolve(unknownFrom, facts), isNull);
    });
    group('from: writ_received (AG-0034, D73)', () {
      const writReceived = Deadline(
        kind: DeadlineKind.workingDays,
        value: 6,
        from: DeadlineFrom.writReceived,
      );

      Facts writFacts(DateTime? receivedAt) => Facts(
        enforcement: Enforcement(
          status: EnforcementStatus.notOpened,
          writSent: true,
          writChannel: SubmissionChannel.inPerson,
          writReceivedAt: receivedAt,
        ),
      );

      test('от writ_received_at — N-й рабочий день, выходные пропускаются', () {
        // Пт 02.10.2026 → Пн 05.10 … Пт 09.10 — пятый, Пн 12.10 — шестой.
        expect(
          resolver.resolve(writReceived, writFacts(DateTime(2026, 10, 2))),
          DateTime(2026, 10, 12),
        );
      });

      test('праздники — по производственному календарю', () {
        // Пт 30.10.2026: 02, 03, 05, 06, 09, 10.11 — 04.11 праздник.
        expect(
          resolver.resolve(writReceived, writFacts(DateTime(2026, 10, 30))),
          DateTime(2026, 11, 10),
        );
      });

      test('нет даты получения или ветки enforcement — null', () {
        expect(resolver.resolve(writReceived, writFacts(null)), isNull);
        expect(resolver.resolve(writReceived, const Facts()), isNull);
      });

      test('лист не направлен — null, даже если дата в деле осталась', () {
        // Правка готового дела скрытое не стирает (D84): после «Да» → «Нет»
        // дата остаётся на сервере; срок возбуждения её тоже не берёт.
        for (final writSent in [false, null]) {
          final facts = Facts(
            enforcement: Enforcement(
              status: EnforcementStatus.notOpened,
              writSent: writSent,
              writReceivedAt: DateTime(2026, 10, 2),
            ),
          );

          expect(resolver.resolve(writReceived, facts), isNull);
        }
      });

      test('submission_template_id и подачи на расчёт не влияют', () {
        const withTemplate = Deadline(
          kind: DeadlineKind.workingDays,
          value: 6,
          from: DeadlineFrom.writReceived,
          submissionTemplateId: _templateId,
        );
        final facts = Facts(
          enforcement: Enforcement(
            writSent: true,
            writReceivedAt: DateTime(2026, 10, 2),
          ),
          submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
        );

        expect(resolver.resolve(withTemplate, facts), DateTime(2026, 10, 12));
      });

      test('вне календаря — null', () {
        expect(
          resolver.resolve(writReceived, writFacts(DateTime(2027, 12, 27))),
          isNull,
        );
      });

      test('dueAfterDelivery — null: отсчёт не от вручения', () {
        expect(
          resolver.dueAfterDelivery(writReceived, DateTime(2026, 10, 2)),
          isNull,
        );
      });
    });

    group('from: last_reply (AG-0047, D83)', () {
      const lastReply = Deadline(
        kind: DeadlineKind.workingDays,
        value: 10,
        from: DeadlineFrom.lastReply,
      );

      test('ответ 06.11 — 10 рабочих дней, срок 20.11 (SPEC AG-0047 §6)', () {
        expect(
          resolver.resolve(
            lastReply,
            const Facts(),
            anchors: DeadlineAnchors(lastReply: DateTime(2026, 11, 6)),
          ),
          DateTime(2026, 11, 20),
        );
      });

      test('ответ 23.10 — 4 ноября выходной, срок 09.11', () {
        expect(
          resolver.resolve(
            lastReply,
            const Facts(),
            anchors: DeadlineAnchors(lastReply: DateTime(2026, 10, 23)),
          ),
          DateTime(2026, 11, 9),
        );
      });

      test('даты нет (бездействие, не отвечено) — null', () {
        expect(resolver.resolve(lastReply, const Facts()), isNull);
      });

      test('подачи и дата листа на расчёт не влияют', () {
        const withTemplate = Deadline(
          kind: DeadlineKind.workingDays,
          value: 10,
          from: DeadlineFrom.lastReply,
          submissionTemplateId: _templateId,
        );
        final facts = Facts(
          enforcement: Enforcement(writReceivedAt: DateTime(2026, 10, 2)),
          submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
        );

        expect(
          resolver.resolve(
            withTemplate,
            facts,
            anchors: DeadlineAnchors(lastReply: DateTime(2026, 11, 6)),
          ),
          DateTime(2026, 11, 20),
        );
        expect(resolver.resolve(withTemplate, facts), isNull);
      });

      test('дата ответа у другого отсчёта не используется', () {
        expect(
          resolver.resolve(
            _workingDays,
            const Facts(),
            anchors: DeadlineAnchors(lastReply: DateTime(2026, 11, 6)),
          ),
          isNull,
        );
      });

      test('dueAfterDelivery — null: отсчёт не от вручения', () {
        expect(
          resolver.dueAfterDelivery(lastReply, DateTime(2026, 11, 6)),
          isNull,
        );
      });
    });

    group('DeadlineResolver.dueAfterDelivery', () {
      final delivered = DateTime(2026, 9, 3);

      test('working_days от вручения — N-й рабочий день', () {
        expect(
          resolver.dueAfterDelivery(_workingDays, delivered),
          DateTime(2026, 9, 25),
        );
      });

      test('calendar_days от вручения — N суток, выходные считаются', () {
        const deadline = Deadline(
          kind: DeadlineKind.calendarDays,
          value: 10,
          from: DeadlineFrom.delivery,
        );

        expect(
          resolver.dueAfterDelivery(deadline, delivered),
          DateTime(2026, 9, 13),
        );
      });

      test('calendar_days меньше суток — null', () {
        const deadline = Deadline(
          kind: DeadlineKind.calendarDays,
          value: 0,
          from: DeadlineFrom.delivery,
        );

        expect(resolver.dueAfterDelivery(deadline, delivered), isNull);
      });

      test('от отказа — null', () {
        const deadline = Deadline(
          kind: DeadlineKind.workingDays,
          value: 10,
          from: DeadlineFrom.refusal,
        );

        expect(resolver.dueAfterDelivery(deadline, delivered), isNull);
      });

      test('неизвестные kind или from — null', () {
        const unknownKind = Deadline(
          kind: DeadlineKind.unknown,
          value: 16,
          from: DeadlineFrom.delivery,
        );
        const unknownFrom = Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.unknown,
        );

        expect(resolver.dueAfterDelivery(unknownKind, delivered), isNull);
        expect(resolver.dueAfterDelivery(unknownFrom, delivered), isNull);
      });

      test('вне календаря — null', () {
        expect(
          resolver.dueAfterDelivery(_workingDays, DateTime(2027, 12, 20)),
          isNull,
        );
      });
    });

    group('даты из ответов спецблока (D89)', () {
      const arrest = Deadline(
        kind: DeadlineKind.months,
        value: 1,
        from: DeadlineFrom.arrestImposed,
      );
      const appraisal = Deadline(
        kind: DeadlineKind.workingDays,
        value: 20,
        from: DeadlineFrom.appraisalDone,
      );
      const ruling = Deadline(
        kind: DeadlineKind.calendarDays,
        value: 10,
        from: DeadlineFrom.rulingReceived,
      );

      test('арест 15.10 — месяц, 15.11 вс → 16.11 (ст. 85 ФЗ-229)', () {
        expect(
          resolver.resolve(
            arrest,
            const Facts(),
            anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 10, 15)),
          ),
          DateTime(2026, 11, 16),
        );
      });

      test('оценка 20.11 — 20 рабочих дней, 18.12 (ч. 6 ст. 87 ФЗ-229)', () {
        expect(
          resolver.resolve(
            appraisal,
            const Facts(),
            anchors: DeadlineAnchors(appraisalDone: DateTime(2026, 11, 20)),
          ),
          DateTime(2026, 12, 18),
        );
      });

      test('новое определение 01.12 — 10 суток, 11.12', () {
        expect(
          resolver.resolve(
            ruling,
            const Facts(),
            anchors: DeadlineAnchors(rulingReceived: DateTime(2026, 12)),
          ),
          DateTime(2026, 12, 11),
        );
      });

      test('у каждого отсчёта — своя дата, чужая не подставляется', () {
        final others = DeadlineAnchors(
          lastReply: DateTime(2026, 11, 6),
          appraisalDone: DateTime(2026, 11, 20),
          rulingReceived: DateTime(2026, 12),
        );

        expect(
          resolver.resolve(arrest, const Facts(), anchors: others),
          isNull,
        );
        expect(
          resolver.resolve(
            _workingDays,
            const Facts(),
            anchors: DeadlineAnchors(arrestImposed: DateTime(2026, 10, 15)),
          ),
          isNull,
        );
      });

      test('даты нет — null; подачи на расчёт не влияют', () {
        const withTemplate = Deadline(
          kind: DeadlineKind.workingDays,
          value: 20,
          from: DeadlineFrom.appraisalDone,
          submissionTemplateId: _templateId,
        );
        final facts = Facts(
          submissions: [_submission(deliveredAt: DateTime(2026, 9, 3))],
        );

        expect(resolver.resolve(withTemplate, facts), isNull);
        expect(resolver.resolve(arrest, const Facts()), isNull);
      });

      test('dueAfterDelivery — null: отсчёт не от вручения', () {
        expect(
          resolver.dueAfterDelivery(arrest, DateTime(2026, 10, 15)),
          isNull,
        );
      });
    });

    group('kind: months от вручения (D89)', () {
      const months = Deadline(
        kind: DeadlineKind.months,
        value: 1,
        from: DeadlineFrom.delivery,
        submissionTemplateId: _templateId,
      );

      test('resolve и dueAfterDelivery — по ст. 16 ФЗ-229', () {
        final facts = Facts(
          submissions: [_submission(deliveredAt: DateTime(2026, 10, 31))],
        );

        expect(resolver.resolve(months, facts), DateTime(2026, 11, 30));
        expect(
          resolver.dueAfterDelivery(months, DateTime(2026, 10, 15)),
          DateTime(2026, 11, 16),
        );
      });
    });
  });
}
