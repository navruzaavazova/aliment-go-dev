import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:reference/reference.dart';

/// Журнал дела как в моке Mockoon (`GET …/events`, AG-0033, AG-0046): все
/// виды событий, ходы (в ленте их нет, D79), текущая и прежняя версии
/// плана, подачи дня двумя каналами, подготовленные документы (D80).
abstract final class HistoryFixture {
  static const caseId = 'case-1';
  static const caseTitle = 'Иванов И. И.';

  /// Дни — от «сегодня» теста, чтобы подписи дат не зависели от года.
  static final DateTime today = DateTime(2026, 10, 30, 12);

  static final Catalog catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'pet_arrest_accounts_property',
        title: 'Арест счетов и имущества',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_admin_liability',
        title:
            'Заявление о привлечении к административной ответственности '
            '(ст. 5.35.1 КоАП)',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_debt_recalc_region',
        title:
            'Ходатайство о перерасчёте задолженности в связи со сменой '
            'региона проживания',
        hasTemplate: true,
      ),
    ],
  );

  static TurnDigest digest({
    required int index,
    required TurnStatus status,
    String turnId = 'turn-1',
    String? gist,
    bool isFirst = false,
    int clarificationsCount = 0,
    int? planVersion,
    TurnFailureCode? failureCode,
    DateTime? createdAt,
  }) => TurnDigest(
    turnId: turnId,
    caseId: caseId,
    index: index,
    status: status,
    failureCode: failureCode,
    gist: gist,
    isFirst: isFirst,
    clarificationsCount: clarificationsCount,
    planVersion: planVersion,
    isResumable: false,
    createdAt: createdAt ?? today,
  );

  /// Подготовлен один документ — «Подготовлен документ «…»», S9.
  static final HistoryDocumentsPrepared preparedOne = HistoryDocumentsPrepared(
    id: 'ev-prepared-one',
    at: today.subtract(const Duration(days: 2, hours: -1)),
    templateIds: const ['pet_admin_liability'],
  );

  /// «Скачать все» — «Подготовлены документы (4 шт.)», S8.
  static final HistoryDocumentsPrepared preparedAll = HistoryDocumentsPrepared(
    id: 'ev-prepared-all',
    at: today.subtract(const Duration(days: 2, minutes: -30)),
    templateIds: const [
      'pet_arrest_accounts_property',
      'pet_admin_liability',
      'pet_debt_recalc_region',
      'complaint_osp_head',
    ],
  );

  /// Первая страница: ход 3 упал по таймауту, подготовленный документ
  /// и набор, ответ пристава, версия 2 (текущая), ход 2 с уточнениями, подачи
  /// дня лично и почтой, версия 1.
  static final List<CaseHistoryItem> firstPage = [
    HistoryTurn(
      id: 'ev-turn-3',
      at: today.subtract(const Duration(hours: 1)),
      digest: digest(
        turnId: 'mock-timeout',
        index: 3,
        status: TurnStatus.failed,
        failureCode: TurnFailureCode.timeout,
      ),
      clarifications: const [],
    ),
    preparedOne,
    preparedAll,
    HistoryResponse(
      id: 'ev-response',
      at: today.subtract(const Duration(days: 2)),
      submissionId: 'sub-5',
      templateId: 'pet_arrest_accounts_property',
      response: SubmissionResponse.refusal,
      appealDueAt: DateTime(2026, 11, 7),
    ),
    HistoryPlanVersion(
      id: 'ev-plan-2',
      at: today.subtract(const Duration(days: 16, hours: -1)),
      version: 2,
      turnId: 'mock-ready-v2',
      stepsCount: 4,
      documentsCount: 4,
      isCurrent: true,
    ),
    HistoryTurn(
      id: 'ev-turn-2',
      at: today.subtract(const Duration(days: 16)),
      digest: digest(
        turnId: 'mock-ready-v2',
        index: 2,
        status: TurnStatus.ready,
        gist: 'Удержания прекратились, долг вырос',
        clarificationsCount: 3,
        planVersion: 2,
      ),
      clarifications: const [
        Clarification(
          questionId: 'q5_1',
          answer: NullAnswerValue(),
          isAssumed: true,
        ),
        Clarification(
          questionId: 'q5_6',
          answer: StringAnswerValue('yes'),
          isAssumed: false,
        ),
        Clarification(
          questionId: 'q7_2',
          answer: StringListAnswerValue(['no_response']),
          isAssumed: false,
        ),
      ],
    ),
    HistorySubmission(
      id: 'ev-submission',
      at: today.subtract(const Duration(days: 16, hours: 2)),
      count: 5,
      channels: const {SubmissionChannel.inPerson},
    ),
    HistorySubmission(
      id: 'ev-submission-post',
      at: today.subtract(const Duration(days: 16, hours: 3)),
      count: 2,
      channels: const {SubmissionChannel.post},
    ),
    HistoryPlanVersion(
      id: 'ev-plan-1',
      at: today.subtract(const Duration(days: 20, hours: 1)),
      version: 1,
      turnId: 'mock-ready',
      stepsCount: 5,
      documentsCount: 8,
      isCurrent: false,
    ),
  ];

  /// Вторая страница: ход 1 и «Дело создано».
  static final List<CaseHistoryItem> secondPage = [
    HistoryTurn(
      id: 'ev-turn-1',
      at: today.subtract(const Duration(days: 20, hours: 2)),
      digest: digest(
        index: 1,
        status: TurnStatus.ready,
        gist: 'Пристав полгода ничего не делает',
        isFirst: true,
        clarificationsCount: 2,
        planVersion: 1,
      ),
      clarifications: const [
        Clarification(
          questionId: 'q5_7',
          answer: NullAnswerValue(),
          isAssumed: false,
        ),
        Clarification(
          questionId: 'q7_2',
          answer: StringListAnswerValue([]),
          isAssumed: false,
        ),
      ],
    ),
    created,
  ];

  static final HistoryCaseCreated created = HistoryCaseCreated(
    id: 'ev-created',
    at: today.subtract(const Duration(days: 20, hours: 3)),
  );

  /// Кадр `#d3` «длинные значения» (SPEC AG-0046 §2): все виды ответа
  /// пристава с длинными названиями документов, одна подача за день, ход
  /// под версией 1.
  static final List<CaseHistoryItem> responsesPage = [
    for (final (int index, SubmissionResponse kind, String templateId)
        in <(int, SubmissionResponse, String)>[
          (0, SubmissionResponse.refusal, 'pet_admin_liability'),
          (1, SubmissionResponse.formalReply, 'pet_debt_recalc_region'),
          (2, SubmissionResponse.certificate, 'pet_arrest_accounts_property'),
          (3, SubmissionResponse.notice, 'pet_admin_liability'),
          (4, SubmissionResponse.fulfilled, 'pet_debt_recalc_region'),
          (5, SubmissionResponse.unknown, 'pet_unknown'),
        ])
      HistoryResponse(
        id: 'ev-response-$index',
        at: today.subtract(Duration(minutes: index)),
        submissionId: 'sub-$index',
        templateId: templateId,
        response: kind,
        appealDueAt:
            kind == SubmissionResponse.refusal ||
                kind == SubmissionResponse.formalReply
            ? DateTime(2026, 11, 20)
            : null,
      ),
    HistorySubmission(
      id: 'ev-submission-one',
      at: today.subtract(const Duration(days: 1)),
      count: 1,
      channels: const {SubmissionChannel.post},
    ),
    // Ход в ленту не попадает, но дело с ним — не черновик.
    HistoryTurn(
      id: 'ev-turn-one',
      at: today.subtract(const Duration(days: 2, minutes: 1)),
      digest: digest(
        turnId: 'mock-ready',
        index: 1,
        status: TurnStatus.ready,
        isFirst: true,
        planVersion: 1,
      ),
      clarifications: const [],
    ),
    HistoryPlanVersion(
      id: 'ev-plan-one',
      at: today.subtract(const Duration(days: 2)),
      version: 1,
      turnId: 'mock-ready',
      stepsCount: 10,
      documentsCount: 14,
      isCurrent: true,
    ),
    created,
  ];

  static CaseHistoryChunk chunk(
    List<CaseHistoryItem> items, {
    String? nextCursor,
  }) => CaseHistoryChunk(
    page: CaseHistoryPage(items: items, nextCursor: nextCursor),
    catalog: catalog,
  );
}
