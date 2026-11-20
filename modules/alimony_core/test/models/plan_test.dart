import 'package:alimony_core/alimony_core.dart';
import 'package:test/test.dart';

Map<String, dynamic> _planJson({
  Map<String, dynamic>? step,
  String algorithm = 'base',
}) => {
  'id': 'plan-1',
  'case_id': 'case-1',
  'turn_id': 'turn-1',
  'version': 2,
  'stale': false,
  'created_at': '2026-09-19T10:00:09Z',
  'missing_fields': {
    'req_open_enforcement': ['creditor.passport'],
  },
  'algorithm': algorithm,
  'summary': 'Производство идёт, пристав бездействует.',
  'assumptions': ['Должник не работает официально.'],
  'warnings': [
    {'code': 'no_gosuslugi', 'text': 'Подавайте лично.'},
  ],
  'steps': [
    step ??
        {
          'n': 1,
          'kind': 'wait',
          'phase': 'now',
          'title': 'Ждём ответа',
          'body': '…',
          'documents': <String>[],
          'condition': null,
          'deadline': {
            'kind': 'working_days',
            'value': 16,
            'from': 'delivery',
            'submission_template_id': 'req_ip_status_info',
          },
          'howto_id': null,
        },
  ],
  'documents': [
    {
      'template_id': 'req_open_enforcement',
      'required': true,
      'condition': null,
    },
  ],
};

void main() {
  group('Plan', () {
    test('разбор плана из контракта', () {
      final plan = Plan.fromJson(_planJson());

      expect(plan.caseId, 'case-1');
      expect(plan.version, 2);
      expect(plan.createdAt, DateTime.utc(2026, 9, 19, 10, 0, 9));
      expect(plan.algorithm, PlanAlgorithm.base);
      expect(plan.missingFields, {
        'req_open_enforcement': ['creditor.passport'],
      });
      expect(
        plan.warnings.single,
        const PlanWarning(code: 'no_gosuslugi', text: 'Подавайте лично.'),
      );
      expect(plan.documents.single.templateId, 'req_open_enforcement');

      final step = plan.steps.single;
      expect(step.kind, StepKind.wait);
      expect(step.phase, PlanPhase.now);
      expect(
        step.deadline,
        const Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.delivery,
          submissionTemplateId: 'req_ip_status_info',
        ),
      );
    });

    test('шаг с условием — группа if', () {
      final plan = Plan.fromJson(
        _planJson(
          step: {
            'n': 3,
            'kind': 'document',
            'phase': 'if',
            'title': 'Жалоба',
            'body': '…',
            'documents': ['complaint_osp_head'],
            'condition': {'text': 'нет ответа', 'depends_on_step': 2},
            'deadline': null,
          },
        ),
      );

      final step = plan.steps.single;
      expect(step.phase, PlanPhase.conditional);
      expect(
        step.condition,
        const StepCondition(text: 'нет ответа', dependsOnStep: 2),
      );
      expect(step.deadline, isNull);
    });

    test('срок без submission_template_id — подачи нет', () {
      final deadline = Deadline.fromJson(const {
        'kind': 'calendar_days',
        'value': 10,
        'from': 'refusal',
      });

      expect(deadline.kind, DeadlineKind.calendarDays);
      expect(deadline.from, DeadlineFrom.refusal);
      expect(deadline.submissionTemplateId, isNull);
    });

    test('неизвестные значения enum → unknown, а не падение (D15)', () {
      final plan = Plan.fromJson(
        _planJson(
          algorithm: 'teleport',
          step: {
            'n': 1,
            'kind': 'pray',
            'phase': 'someday',
            'title': 'Шаг',
            'body': '…',
            'documents': <String>[],
            'condition': null,
            'deadline': {'kind': 'hours', 'value': 1, 'from': 'birthday'},
          },
        ),
      );
      final step = plan.steps.single;

      expect(plan.algorithm, PlanAlgorithm.unknown);
      expect(step.kind, StepKind.unknown);
      expect(step.phase, PlanPhase.unknown);
      expect(step.deadline!.kind, DeadlineKind.unknown);
      expect(step.deadline!.from, DeadlineFrom.unknown);
    });

    test('срок от получения листа — from: writ_received (AG-0034)', () {
      final plan = Plan.fromJson(
        _planJson(
          step: {
            'n': 1,
            'kind': 'wait',
            'phase': 'now',
            'title': 'Подождите',
            'body': '…',
            'documents': <String>[],
            'condition': null,
            'deadline': {
              'kind': 'working_days',
              'value': 6,
              'from': 'writ_received',
            },
          },
        ),
      );
      final deadline = plan.steps.single.deadline!;

      expect(deadline.from, DeadlineFrom.writReceived);
      expect(deadline.submissionTemplateId, isNull);
      expect(deadline.toJson()['from'], 'writ_received');
    });

    test('round trip toJson → fromJson', () {
      final plan = Plan.fromJson(_planJson());

      expect(Plan.fromJson(plan.toJson()), plan);
    });
  });

  group('Plan — спецблоки (D74)', () {
    Map<String, dynamic> blockStep() => {
      'n': 5,
      'kind': 'document',
      'phase': 'now',
      'title': 'Заявление по 5.35.1 КоАП',
      'body': '…',
      'documents': ['req_koap_5_35_1'],
      'condition': null,
      'deadline': null,
      'block_id': 'koap_5_35_1',
      'warnings': [
        {'code': 'lawyer_required', 'text': 'Нужна помощь юриста.'},
      ],
      'checklist_id': 'admin_claim_docs',
      'links': ['fssp_ip_database', 'penalty_calc'],
      'go_to_block': 'uk_157',
      'alternatives': [
        {
          'title': 'Административный иск',
          'body': '…',
          'documents': ['claim_admin_calc'],
        },
        {
          'title': 'Иск об определении задолженности',
          'body': '…',
          'documents': <String>[],
        },
      ],
    };

    test('старый план без blocks и полей шага блока разбирается', () {
      final plan = Plan.fromJson(_planJson());
      final step = plan.steps.single;

      expect(plan.blocks, isEmpty);
      expect(step.blockId, isNull);
      expect(step.warnings, isEmpty);
      expect(step.checklistId, isNull);
      expect(step.links, isEmpty);
      expect(step.goToBlock, isNull);
      expect(step.alternatives, isEmpty);
      expect(step.switchStatus, isNull);
    });

    test('switch_status (AG-0048, D84): not_opened, незнакомое — unknown', () {
      Map<String, dynamic> withSwitch(Object? value) =>
          _planJson(step: {...blockStep(), 'switch_status': value});

      expect(
        Plan.fromJson(withSwitch('not_opened')).steps.single.switchStatus,
        EnforcementStatus.notOpened,
      );
      expect(
        Plan.fromJson(withSwitch('reopened')).steps.single.switchStatus,
        EnforcementStatus.unknown,
      );
      expect(Plan.fromJson(withSwitch(null)).steps.single.switchStatus, isNull);
      final step = Plan.fromJson(withSwitch('not_opened')).steps.single;
      expect(step.toJson()['switch_status'], 'not_opened');
    });

    test(
      'шаг блока: метка, предупреждения, чек-лист, сайты, переход, «или»',
      () {
        final step = Plan.fromJson(_planJson(step: blockStep())).steps.single;

        expect(step.blockId, 'koap_5_35_1');
        expect(step.warnings.single.code, 'lawyer_required');
        expect(step.checklistId, 'admin_claim_docs');
        expect(step.links, [StepLink.fsspIpDatabase, StepLink.penaltyCalc]);
        expect(step.goToBlock, 'uk_157');
        expect(step.alternatives, hasLength(2));
        expect(
          step.alternatives.first,
          const StepAlternative(
            title: 'Административный иск',
            body: '…',
            documents: ['claim_admin_calc'],
          ),
        );
      },
    );

    test('blocks: в плане и закрыт с кодом причины', () {
      final plan = Plan.fromJson({
        ..._planJson(step: blockStep()),
        'blocks': [
          {'block_id': 'search', 'state': 'in_plan', 'reason_code': null},
          {
            'block_id': 'koap_5_35_1',
            'state': 'closed',
            'reason_code': 'no_grounds',
          },
        ],
      });

      expect(plan.blocks, const [
        PlanBlock(blockId: 'search', state: BlockState.inPlan),
        PlanBlock(
          blockId: 'koap_5_35_1',
          state: BlockState.closed,
          reasonCode: 'no_grounds',
        ),
      ]);
    });

    test('«Действий не требуется» — no_action без шагов', () {
      final plan = Plan.fromJson({
        ..._planJson(algorithm: 'no_action'),
        'steps': <Object>[],
        'documents': <Object>[],
      });

      expect(plan.algorithm, PlanAlgorithm.noAction);
      expect(plan.steps, isEmpty);
    });

    test('незнакомые состояние блока и сайт → unknown (D15)', () {
      final plan = Plan.fromJson({
        ..._planJson(
          step: {
            ...blockStep(),
            'links': ['gosuslugi', 'torgi_gov_lots'],
          },
        ),
        'blocks': [
          {'block_id': 'search', 'state': 'paused', 'reason_code': null},
        ],
      });

      expect(plan.blocks.single.state, BlockState.unknown);
      expect(plan.steps.single.links, [
        StepLink.unknown,
        StepLink.torgiGovLots,
      ]);
    });

    test('инструкция клиента и реестр розыска (D82)', () {
      final step = Plan.fromJson(
        _planJson(
          step: {
            ...blockStep(),
            'howto_id': 'lot_search',
            'links': ['fssp_wanted_search'],
          },
        ),
      ).steps.single;

      expect(step.howtoId, 'lot_search');
      expect(step.links, [StepLink.fsspWantedSearch]);
      expect(
        Plan.fromJson(_planJson(step: blockStep())).steps.single.howtoId,
        isNull,
      );
    });

    test('административный иск (D83): предупреждения блока, overdue_documents, last_reply, PDF', () {
      final plan = Plan.fromJson({
        ..._planJson(
          step: {
            ...blockStep(),
            'documents': ['claim_admin'],
            'overdue_documents': ['pet_restore_deadline'],
            'deadline': {
              'kind': 'working_days',
              'value': 10,
              'from': 'last_reply',
            },
            'links': ['admin_claim_guide'],
          },
        ),
        'blocks': [
          {
            'block_id': 'admin_claim',
            'state': 'in_plan',
            'reason_code': null,
            'warnings': [
              {'code': 'pretrial_not_passed', 'text': ''},
            ],
          },
        ],
      });
      final step = plan.steps.single;

      expect(step.overdueDocuments, ['pet_restore_deadline']);
      expect(step.deadline?.from, DeadlineFrom.lastReply);
      expect(step.links, [StepLink.adminClaimGuide]);
      expect(plan.blocks.single.warnings, const [
        PlanWarning(code: 'pretrial_not_passed', text: ''),
      ]);
      expect(Plan.fromJson(plan.toJson()), plan);
    });

    test('старый план без полей D83 — пусто', () {
      final plan = Plan.fromJson({
        ..._planJson(step: blockStep()),
        'blocks': [
          {'block_id': 'search', 'state': 'in_plan', 'reason_code': null},
        ],
      });

      expect(plan.steps.single.overdueDocuments, isEmpty);
      expect(plan.blocks.single.warnings, isEmpty);
    });

    test('StepLink.fromId — id строкой из банка (D82)', () {
      expect(StepLink.fromId('rosim_regional'), StepLink.rosimRegional);
      expect(StepLink.fromId('fssp_wanted_search'), StepLink.fsspWantedSearch);
      expect(StepLink.fromId('admin_claim_guide'), StepLink.adminClaimGuide);
      expect(StepLink.fromId('gosuslugi'), StepLink.unknown);
      expect(StepLink.fromId(null), isNull);
      // Разбор строкой не отстаёт от JSON плана: id каждого значения
      // из toJson шага читается обратно в то же значение.
      for (final link in StepLink.values.where((l) => l != StepLink.unknown)) {
        final step = PlanStep(
          n: 1,
          kind: StepKind.check,
          phase: PlanPhase.now,
          title: '',
          body: '',
          links: [link],
        );
        final id = (step.toJson()['links'] as List<Object?>).single as String?;

        expect(StepLink.fromId(id), link, reason: id);
      }
    });

    test('round trip со спецблоками', () {
      final plan = Plan.fromJson({
        ..._planJson(step: blockStep()),
        'blocks': [
          {
            'block_id': 'koap_5_35_1',
            'state': 'closed',
            'reason_code': 'no_grounds',
          },
        ],
      });

      expect(Plan.fromJson(plan.toJson()), plan);
      expect(plan.toJson()['blocks'], [
        {
          'block_id': 'koap_5_35_1',
          'state': 'closed',
          'reason_code': 'no_grounds',
          'warnings': <Object?>[],
        },
      ]);
    });
  });
}
