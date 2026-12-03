import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:reference/reference.dart';

/// Дело «Мои подачи» со всеми состояниями треков (AG-0023 SPEC §3) —
/// как в Mockoon. «Сегодня» — 9 октября 2026.
abstract final class SubmissionsFixture {
  static const caseId = 'case-1';
  static const turnId = 'turn-1';
  static const caseTitle = 'Иванов И. И.';

  static String id(int n) => 'sub-$n';

  static const complaint = 'complaint_osp_head';

  static Submission submission(
    int n,
    String templateId,
    DateTime submittedAt, {
    SubmissionChannel channel = SubmissionChannel.inPerson,
    DateTime? deliveredAt,
    bool isInTransit = false,
    SubmissionResponse response = SubmissionResponse.none,
    DateTime? responseAt,
    RefusalKind? refusalKind,
  }) => Submission(
    id: id(n),
    templateId: templateId,
    submittedAt: submittedAt,
    channel: channel,
    deliveredAt: isInTransit ? null : deliveredAt ?? submittedAt,
    response: response,
    responseAt: responseAt,
    refusalKind: refusalKind,
  );

  static SubmissionTrack track(
    int n,
    SubmissionTrackState state, {
    TrackDeadlineKind kind = TrackDeadlineKind.workingDays,
    TrackDeadlineFrom? from = TrackDeadlineFrom.delivery,
    int? total = 16,
    int? elapsed,
    DateTime? dueAt,
    String? exit,
    bool exitInPlan = false,
  }) => SubmissionTrack(
    submissionId: id(n),
    state: state,
    deadlineKind: kind,
    deadlineFrom: from,
    deadlineTotal: total,
    elapsed: elapsed,
    dueAt: dueAt,
    exitTemplateId: exit,
    exitInPlan: exitInPlan,
  );

  static final waiting = (
    submission(1, 'req_ip_status_info', DateTime(2026, 9, 18)),
    track(
      1,
      SubmissionTrackState.waiting,
      elapsed: 14,
      dueAt: DateTime(2026, 10, 12),
    ),
  );

  static final check = (
    submission(2, 'req_uk_157', DateTime(2026, 10, 5)),
    track(
      2,
      SubmissionTrackState.check,
      kind: TrackDeadlineKind.calendarDays,
      total: 10,
      elapsed: 4,
      dueAt: DateTime(2026, 10, 15),
    ),
  );

  static final overdue = (
    submission(3, 'pet_property_financial_check', DateTime(2026, 8, 20)),
    track(
      3,
      SubmissionTrackState.overdue,
      elapsed: 16,
      dueAt: DateTime(2026, 9, 11),
      exit: complaint,
      exitInPlan: true,
    ),
  );

  static final inTransit = (
    submission(
      4,
      'pet_arrest_accounts_property',
      DateTime(2026, 10, 6),
      channel: SubmissionChannel.post,
      isInTransit: true,
    ),
    track(4, SubmissionTrackState.inTransit),
  );

  static final appeal = (
    submission(
      5,
      'req_koap_5_35_1',
      DateTime(2026, 9, 22),
      response: SubmissionResponse.refusal,
      responseAt: DateTime(2026, 10, 6),
      refusalKind: RefusalKind.motivated,
    ),
    track(
      5,
      SubmissionTrackState.appeal,
      kind: TrackDeadlineKind.calendarDays,
      from: TrackDeadlineFrom.decision,
      total: 10,
      elapsed: 3,
      dueAt: DateTime(2026, 10, 16),
      exit: 'complaint_koap_refusal_ruling',
    ),
  );

  static final formalReply = (
    submission(
      6,
      'pet_travel_ban',
      DateTime(2026, 9),
      response: SubmissionResponse.formalReply,
      responseAt: DateTime(2026, 9, 15),
    ),
    track(
      6,
      SubmissionTrackState.closed,
      kind: TrackDeadlineKind.none,
      from: null,
      total: null,
      exit: complaint,
      exitInPlan: true,
    ),
  );

  static final expired = (
    submission(
      7,
      'pet_registration_ban',
      DateTime(2026, 8, 10),
      channel: SubmissionChannel.post,
      deliveredAt: DateTime(2026, 8, 14),
      response: SubmissionResponse.refusal,
      responseAt: DateTime(2026, 9),
    ),
    track(
      7,
      SubmissionTrackState.closed,
      from: TrackDeadlineFrom.refusal,
      total: 10,
      elapsed: 10,
      dueAt: DateTime(2026, 9, 15),
      exit: complaint,
    ),
  );

  /// Справка — трек как у отписки: `closed`, выход — жалоба начальнику
  /// ОСП (D67).
  static final certificate = (
    submission(
      8,
      'pet_base_mock_01',
      DateTime(2026, 8, 5),
      response: SubmissionResponse.certificate,
      responseAt: DateTime(2026, 8, 25),
    ),
    track(
      8,
      SubmissionTrackState.closed,
      kind: TrackDeadlineKind.none,
      from: null,
      total: null,
      exit: complaint,
    ),
  );

  /// Уведомление — как справка (D67).
  static final notice = (
    submission(
      12,
      'pet_base_mock_02',
      DateTime(2026, 9, 2),
      response: SubmissionResponse.notice,
      responseAt: DateTime(2026, 9, 20),
    ),
    track(
      12,
      SubmissionTrackState.closed,
      kind: TrackDeadlineKind.none,
      from: null,
      total: null,
      exit: complaint,
    ),
  );

  static final fulfilled = (
    submission(
      9,
      'pet_search_measures',
      DateTime(2026, 7, 15),
      response: SubmissionResponse.fulfilled,
      responseAt: DateTime(2026, 8),
    ),
    track(9, SubmissionTrackState.fulfilled, kind: TrackDeadlineKind.none),
  );

  static final sent = (
    submission(
      10,
      'req_search_overview',
      DateTime(2026, 9, 10),
      channel: SubmissionChannel.post,
      deliveredAt: DateTime(2026, 9, 14),
    ),
    track(10, SubmissionTrackState.sent, kind: TrackDeadlineKind.none),
  );

  static final unknown = (
    submission(11, 'pet_base_mock_02', DateTime(2026, 9, 5)),
    track(11, SubmissionTrackState.unknown),
  );

  /// Жалоба в прокуратуру — ждём без срока (ответ 1 от 27.11, AG-0054):
  /// трек без `due_at`, срок ответа — `response_term` каталога. Не в [all]:
  /// счётчики и снимки AG-0023 не сдвигаются.
  static final prosecutor = (
    submission(
      13,
      'complaint_prosecutor_mock',
      DateTime(2026, 9, 26),
      channel: SubmissionChannel.post,
    ),
    track(
      13,
      SubmissionTrackState.waiting,
      kind: TrackDeadlineKind.none,
      from: null,
      total: null,
    ),
  );

  static List<(Submission, SubmissionTrack)> get all => [
    waiting,
    check,
    overdue,
    inTransit,
    appeal,
    formalReply,
    expired,
    certificate,
    fulfilled,
    sent,
    unknown,
    notice,
  ];

  static Case caseEntity([
    List<(Submission, SubmissionTrack)>? pairs,
    CaseStatus status = CaseStatus.active,
  ]) {
    final items = pairs ?? all;

    return Case(
      id: caseId,
      title: caseTitle,
      status: status,
      planStatus: PlanStatus.actual,
      createdAt: DateTime.utc(2026, 9),
      updatedAt: DateTime.utc(2026, 10, 9),
      facts: Facts(submissions: [for (final (s, _) in items) s]),
      submissionTracks: [for (final (_, t) in items) t],
    );
  }

  static final Catalog catalog = Catalog(
    version: 'v1',
    items: const [
      CatalogItem(
        id: 'req_ip_status_info',
        title: 'Заявление о ходе производства',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'req_uk_157',
        title: 'Заявление о возбуждении уголовного дела',
        hasTemplate: false,
        category: 'uk_157',
      ),
      CatalogItem(
        id: 'pet_property_financial_check',
        title: 'Проверка имущественного положения',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'pet_arrest_accounts_property',
        title: 'Ходатайство об аресте счетов',
        hasTemplate: true,
      ),
      CatalogItem(
        id: 'req_koap_5_35_1',
        title: 'Заявление по ст. 5.35.1 КоАП',
        hasTemplate: false,
        category: 'koap_5_35_1',
      ),
      CatalogItem(
        id: 'pet_travel_ban',
        title: 'Ограничение выезда',
        hasTemplate: false,
      ),
      CatalogItem(
        id: 'pet_registration_ban',
        title: 'Запрет регистрационных действий',
        hasTemplate: false,
      ),
      CatalogItem(
        id: 'pet_base_mock_01',
        title: 'Заявление о розыске',
        hasTemplate: false,
      ),
      CatalogItem(
        id: 'pet_search_measures',
        title: 'Меры розыска',
        hasTemplate: false,
      ),
      CatalogItem(
        id: 'req_search_overview',
        title: 'Жалоба в прокуратуру',
        hasTemplate: false,
      ),
      CatalogItem(
        id: complaint,
        title: 'Жалоба начальнику ОСП',
        hasTemplate: false,
      ),
      CatalogItem(
        id: 'complaint_prosecutor_mock',
        title: 'Жалоба в прокуратуру',
        hasTemplate: false,
        addressee: CatalogAddressee.prosecutor,
        responseTerm: 'до 30 дней',
      ),
      CatalogItem(
        id: 'complaint_koap_refusal_ruling',
        title: 'Жалоба на определение',
        hasTemplate: false,
      ),
    ],
  );

  static final DateTime planCreatedAt = DateTime.utc(2026, 9, 19, 10);

  static const complaintDeadline = Deadline(
    kind: DeadlineKind.workingDays,
    value: 10,
    from: DeadlineFrom.delivery,
  );

  /// План с жалобой начальнику ОСП в шаге 3.
  static final Plan plan = Plan(
    id: 'plan-1',
    caseId: caseId,
    turnId: turnId,
    version: 1,
    createdAt: planCreatedAt,
    algorithm: PlanAlgorithm.base,
    summary: 'Сводка',
    steps: const [
      PlanStep(
        n: 3,
        kind: StepKind.document,
        phase: PlanPhase.conditional,
        title: 'Жалоба начальнику ОСП',
        body: 'Если отписка',
        documents: [complaint],
        deadline: complaintDeadline,
      ),
    ],
    documents: const [PlanDocument(templateId: complaint, required: true)],
  );

  static Turn turn({TurnResult? result}) => Turn(
    id: turnId,
    caseId: caseId,
    status: TurnStatus.ready,
    input: const MessageTurnInput('Пристав бездействует'),
    createdAt: planCreatedAt,
    result: result ?? ReadyTurnResult(plan),
  );
}
