import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:history/domain/usecases/load_case_history_use_case.dart';
import 'package:reference/reference.dart';

/// Журнал дела как в моке Mockoon (`GET …/events`, AG-0033): все пять
/// видов событий, раскрываемые ходы, текущая и прежняя версии плана.
abstract final class HistoryFixture {
  static const caseId = 'case-1';
  static const caseTitle = 'Иванов И. И.';

  /// Дни — от «сегодня» теста, чтобы подписи дат не зависели от года.
  static final DateTime today = DateTime(2026, 10, 30, 12);

  static final QuestionBank bank = QuestionBank(
    version: 'mock-3',
    questions: const [
      Question(
        id: 'q5_1',
        block: 'debtor',
        text: 'Чем занимается должник?',
        type: QuestionType.single,
        options: [
          QuestionOption(value: 'official', label: 'Работает официально'),
          QuestionOption(value: 'unemployed', label: 'Не работает'),
        ],
        field: 'debtor_profile.employment',
      ),
      Question(
        id: 'q5_6',
        block: 'debtor',
        text: 'Ездит ли должник на автомобиле?',
        type: QuestionType.single,
        options: [
          QuestionOption(value: 'yes', label: 'Да'),
          QuestionOption(value: 'no', label: 'Нет'),
          QuestionOption(value: 'unknown', label: 'Не знаю'),
        ],
        field: 'debtor_profile.drives_car',
      ),
      Question(
        id: 'q5_7',
        block: 'debtor',
        text: 'Работодатель — название, адрес',
        type: QuestionType.fields,
        options: [],
        field: 'debtor.employer',
        fields: [QuestionField(key: 'name', label: 'Название', required: true)],
      ),
      Question(
        id: 'q7_2',
        block: 'bailiff',
        text: 'Что мешает взысканию?',
        type: QuestionType.multi,
        options: [
          QuestionOption(value: 'inaction', label: 'Пристав бездействует'),
          QuestionOption(
            value: 'no_response',
            label: 'Пристав не отвечает на обращения',
          ),
          QuestionOption(
            value: 'none',
            label: 'Ничего из этого',
            exclusive: true,
          ),
        ],
        field: 'bailiff_work.problems',
      ),
    ],
  );

  static final Catalog catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'pet_arrest_accounts_property',
        title: 'Арест счетов и имущества',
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

  /// Первая страница: ход 3 упал по таймауту, ответ пристава, версия 2
  /// (текущая), ход 2 с уточнениями, подача, версия 1.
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
      channel: SubmissionChannel.inPerson,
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

  static CaseHistoryChunk chunk(
    List<CaseHistoryItem> items, {
    String? nextCursor,
  }) => CaseHistoryChunk(
    page: CaseHistoryPage(items: items, nextCursor: nextCursor),
    bank: bank,
    catalog: catalog,
  );
}
