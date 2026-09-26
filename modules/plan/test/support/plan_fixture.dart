import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';

/// Фикстуры S8 по референсу AG-0015: формулировки — наши заглушки,
/// не правила клиента.
abstract final class PlanFixture {
  static const caseId = 'case-1';
  static const turnId = 'turn-1';
  static const caseTitle = 'Иванов И. И.';
  static const situationText = 'Пристав не отвечает полгода.';

  static final DateTime createdAt = DateTime.utc(2026, 9, 19, 10);

  /// «Сегодня» в тестах: до срока ответа 12 октября.
  static final DateTime today = DateTime(2026, 9, 25);

  static final Catalog catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'req_ip_status_info',
        title: 'Заявление о ходе производства',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_property_financial_check',
        title: 'Выявление имущества и доходов',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_arrest_accounts_property',
        title: 'Арест счетов и имущества',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'complaint_osp_head',
        title: 'Жалоба начальнику ОСП',
        hasTemplate: false,
      ),
    ],
  );

  static const baseDocuments = [
    'req_ip_status_info',
    'pet_property_financial_check',
    'pet_arrest_accounts_property',
  ];

  static PlanStep step({
    required int n,
    String title = 'Шаг',
    String body = 'Что делать',
    StepKind kind = StepKind.action,
    PlanPhase phase = PlanPhase.now,
    List<String> documents = const [],
    StepCondition? condition,
    Deadline? deadline,
  }) => PlanStep(
    n: n,
    kind: kind,
    phase: phase,
    title: title,
    body: body,
    documents: documents,
    condition: condition,
    deadline: deadline,
  );

  /// S8: база с документами, предупреждение, допущение, «сейчас» и «если».
  static Plan withDocuments({
    PlanAlgorithm algorithm = PlanAlgorithm.base,
    List<PlanStep>? steps,
  }) => Plan(
    id: 'plan-1',
    caseId: caseId,
    turnId: turnId,
    version: 1,
    createdAt: createdAt,
    algorithm: algorithm,
    summary:
        'Пристав не совершает исполнительных действий. Подаём базовый '
        'комплекс ходатайств сразу, одним визитом.',
    missingFields: const {
      'pet_arrest_accounts_property': ['creditor.bank_account'],
    },
    warnings: const [
      PlanWarning(
        code: 'coap',
        text:
            'Заявление по ст. 5.35.1 КоАП обязательно — долг больше двух '
            'месяцев.',
      ),
    ],
    assumptions: const ['Исходим из того, что должник не работает официально.'],
    steps:
        steps ??
        [
          step(
            n: 1,
            kind: StepKind.document,
            title: 'Подайте базовые ходатайства — все сразу',
            body: '3 документа · одним визитом · штамп на каждом',
            documents: baseDocuments,
            deadline: const Deadline(
              kind: DeadlineKind.workingDays,
              value: 16,
              from: DeadlineFrom.delivery,
            ),
          ),
          step(
            n: 2,
            title: 'Проверьте должника в сервисе «Розыск» ФССП',
            body: 'Раз в неделю · 5 минут',
          ),
          step(
            n: 3,
            kind: StepKind.document,
            phase: PlanPhase.conditional,
            title: 'жалоба начальнику ОСП',
            documents: const ['complaint_osp_head'],
            condition: const StepCondition(
              text: 'Пришла отписка или срок истёк',
              dependsOnStep: 1,
            ),
          ),
        ],
    documents: [
      for (final id in [...baseDocuments, 'complaint_osp_head'])
        PlanDocument(templateId: id, required: true),
    ],
  );

  /// S8-wait: документов нет, шаг ожидания ссылается на подачу.
  static Plan waiting() => Plan(
    id: 'plan-2',
    caseId: caseId,
    turnId: turnId,
    version: 2,
    createdAt: createdAt,
    algorithm: PlanAlgorithm.base,
    summary:
        'Базовый комплекс подан 18 сентября. Пока идёт срок ответа, новые '
        'ходатайства подавать рано — они не ускорят пристава.',
    steps: [
      step(
        n: 1,
        kind: StepKind.wait,
        title: 'Дождитесь ответа пристава',
        body: 'Ответ приходит почтой или в ОСП',
        deadline: const Deadline(
          kind: DeadlineKind.workingDays,
          value: 16,
          from: DeadlineFrom.delivery,
          submissionTemplateId: 'req_ip_status_info',
        ),
      ),
      step(
        n: 2,
        title: 'Проверьте должника в сервисе «Розыск» ФССП',
        body: 'Раз в неделю · без документов · 5 минут',
      ),
      step(
        n: 3,
        kind: StepKind.document,
        phase: PlanPhase.conditional,
        title: 'жалоба начальнику ОСП',
        documents: const ['complaint_osp_head'],
        condition: const StepCondition(text: 'Пришла отписка или срок истёк'),
      ),
    ],
  );

  /// Дело: подача базового запроса вручена 18 сентября 2026.
  static Case caseEntity({List<Submission>? submissions}) => Case(
    id: caseId,
    title: caseTitle,
    status: CaseStatus.active,
    planStatus: PlanStatus.actual,
    createdAt: DateTime.utc(2026, 9),
    updatedAt: createdAt,
    facts: Facts(
      submissions:
          submissions ??
          [
            Submission(
              templateId: 'req_ip_status_info',
              submittedAt: DateTime(2026, 9, 18),
              channel: SubmissionChannel.inPerson,
              deliveredAt: DateTime(2026, 9, 18),
            ),
          ],
      situation: const Situation(text: situationText),
    ),
  );

  static Turn turn({
    TurnStatus status = TurnStatus.ready,
    TurnResult? result,
  }) => Turn(
    id: turnId,
    caseId: caseId,
    status: status,
    input: const MessageTurnInput('Пристав бездействует'),
    createdAt: createdAt,
    completedAt: DateTime.utc(2026, 9, 19, 10, 0, 9),
    result: result,
  );
}
