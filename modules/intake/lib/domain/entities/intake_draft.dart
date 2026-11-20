import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/domain/entities/intake_step.dart';
import 'package:intake/domain/entities/parties_draft.dart';
import 'package:intake/domain/entities/writ_draft.dart';
import 'package:json_annotation/json_annotation.dart';

part 'intake_draft.g.dart';

/// Черновик анкеты — то, что человек заполнил, какие шаги прошёл и где
/// остановился.
///
/// Живёт локально в `SecureStorage` (ФИО, адреса и дети — ПДн), пишется раз
/// в шаг и переживает перезапуск. Состояния отправки (`case_id`, флаг
/// «не отправлено») здесь нет намеренно: им владеет data-слой, и экран
/// не может его затереть, сохранив свою копию черновика (D45).
///
/// Черновик — не факты: у полей с «Не знаю» здесь три состояния, а `Facts`
/// различает только значение и `null` (D44).
@JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
class IntakeDraft extends Equatable {
  const IntakeDraft({
    this.step = IntakeStep.status,
    this.completedSteps = const {},
    this.parties = const PartiesDraft(),
    this.children = const [],
    this.writ = const WritDraft(),
    this.enforcement = const EnforcementDraft(),
    this.debtor = const DebtorDraft(),
    this.submissions = const [],
  });

  /// Черновик до AG-0034 шага статуса не знает: статус в нём выбирался
  /// на S4.4. Выбран — шаг статуса считается пройденным, иначе снимок
  /// фактов потерял бы статус, а анкета открылась бы на шаге 1. Не выбран —
  /// анкета откроется на шаге статуса ([resumeStep]).
  factory IntakeDraft.fromJson(Map<String, dynamic> json) {
    final draft = _$IntakeDraftFromJson(json);
    final isStatusChosen = switch (draft.enforcement.status) {
      EnforcementStatus.unknown || null => false,
      _ => true,
    };

    return isStatusChosen && !draft.isCompleted(IntakeStep.status)
        ? draft.copyWith(
            completedSteps: {...draft.completedSteps, IntakeStep.status},
          )
        : draft;
  }

  /// Где человек остановился — сюда он вернётся после перезапуска.
  @JsonKey(unknownEnumValue: IntakeStep.status)
  final IntakeStep step;

  /// Пройденные шаги — по ним собирается патч (D44): непройденный шаг ключей
  /// не даёт, на пройденном незаполненное уходит `null`.
  ///
  /// Не выводится из [step]: указатель едет назад, когда человек возвращается
  /// на прошлый шаг, а пройденный шаг пройденным и остаётся. Хранилище
  /// объединяет набор с уже сохранённым; сузить его может только смена
  /// статуса ([withStatusChanged]).
  final Set<IntakeStep> completedSteps;

  final PartiesDraft parties;
  final List<ChildDraft> children;
  final WritDraft writ;
  final EnforcementDraft enforcement;

  /// Шаг S4.6. Черновик до AG-0025 ключа не знает — читается пустым.
  final DebtorDraft debtor;

  /// Подачи шага S4.5 в порядке добавления — сразу модель фактов: форма
  /// S4.5b отдаёт только проверенную подачу, «не знаю» в ней нет.
  /// Черновик до AG-0019 ключа не знает — читается пустым списком.
  final List<Submission> submissions;

  bool isCompleted(IntakeStep step) => completedSteps.contains(step);

  /// Шаги анкеты по выбранному статусу производства (D73) и ответу
  /// о листе (D84).
  IntakeRoute get route =>
      IntakeRoute.of(enforcement.status, writSent: enforcement.writSent);

  /// Шаг, на котором анкета откроется. Обычно [step], но возвраты:
  /// - шаг статуса не пройден, а черновик дальше него (до AG-0034 статус
  ///   спрашивал S4.4) — на шаг статуса: от него зависят остальные шаги;
  /// - «не возбуждено» без ответа о листе (черновик до AG-0048 спрашивал
  ///   его на S4.4) — на шаг статуса: от ответа зависит маршрут (D84);
  /// - сумма долга (AG-0024, ответ клиента 17) и регион (D67, ответ
  ///   клиента 3.2) обязательны, и черновик, сохранённый дальше S4.4 без
  ///   них (дело до AG-0024 или AG-0028), открывается на S4.4 — иначе
  ///   «Готово» на S4.5 увело бы дело дальше без них. Долг — только
  ///   «Возбуждено» и «Окончено», регион — везде, кроме «не возбуждено»
  ///   с направленным листом (D84);
  /// - черновик, сохранённый дальше S4.6, когда шага ещё не было (до
  ///   AG-0025), открывается на S4.6 — иначе вопросы группы 1 ушли бы в S7
  ///   и не поместились бы в лимит хода (D64). Шаг пройден — возврата нет,
  ///   даже если он пуст: обязательных полей в нём нет. Только если S4.6
  ///   есть в маршруте;
  /// - шага нет в маршруте (черновик стоял на S4.6 или подачах, а статус —
  ///   «не возбуждено» или «окончено») — на последний шаг маршрута.
  ///
  /// Сначала S4.4: с него «Дальше» и так ведёт на S4.6.
  IntakeStep get resumeStep {
    final route = this.route;

    if (!isCompleted(IntakeStep.status) && step != IntakeStep.status) {
      return IntakeStep.status;
    }
    final isNotOpened = enforcement.status == EnforcementStatus.notOpened;
    if (isNotOpened &&
        enforcement.writSent == null &&
        step != IntakeStep.status) {
      return IntakeStep.status;
    }
    final needsDebt = !isNotOpened;
    final needsRegion = !(isNotOpened && (enforcement.writSent ?? false));
    if (_isBeyond(IntakeStep.enforcement) &&
        ((needsDebt && enforcement.debtAmount == null) ||
            (needsRegion && enforcement.region == null))) {
      return IntakeStep.enforcement;
    }
    if (route.contains(IntakeStep.debtor) &&
        _isBeyond(IntakeStep.debtor) &&
        !isCompleted(IntakeStep.debtor)) {
      return IntakeStep.debtor;
    }

    return route.contains(step) ? step : route.last;
  }

  /// Смена статуса производства (D73): поля S4.4 чужой ветки стираются
  /// (`EnforcementDraft.withStatus`, D47), а шаги, которых в новом маршруте
  /// нет, — вместе с ответами: S4.6 — пустой, подачи — пустой список, из
  /// пройденных они уходят. Остальные пройденные шаги остаются пройденными:
  /// их снимок сотрёт поля чужой ветки на сервере.
  ///
  /// Сужает [completedSteps] — сохранять только режимом записи, который
  /// заменяет набор (`SaveIntakeStatusUseCase`).
  IntakeDraft withStatusChanged(EnforcementStatus status) {
    final changed = enforcement.withStatus(status);
    final route = IntakeRoute.of(status, writSent: changed.writSent);

    return copyWith(
      completedSteps: completedSteps.where(route.contains).toSet(),
      enforcement: changed,
      debtor: route.contains(IntakeStep.debtor) ? debtor : const DebtorDraft(),
      submissions: route.contains(IntakeStep.submissions)
          ? submissions
          : const <Submission>[],
    );
  }

  /// Смена ответа «Вы уже направляли исполнительный лист в ОСП?» при
  /// «не возбуждено» (D84): поля S4.4 чужой ветки стираются
  /// (`EnforcementDraft.withWritSent`, D47), шаги вне нового маршрута
  /// уходят из пройденных вместе с ответами: «да» стирает стороны и ИД.
  /// Дети в ветке «не возбуждено» не спрашиваются и не стираются.
  ///
  /// Анкета готового дела ([caseBaseline] — дело, каким оно пришло, D84)
  /// стороны и ИД не стирает: в ветке «да» их шагов нет и патч их не шлёт,
  /// а в «нет» они открываются заполненными. Поля «Подачи листа»
  /// возвращаются к значениям дела — иначе «да» → «нет» открыло бы ОСП
  /// пустым, и патч стёр бы его на сервере.
  ///
  /// Сужает [completedSteps] — сохранять, как и смену статуса, режимом
  /// записи, который заменяет набор (`SaveIntakeStatusUseCase`).
  IntakeDraft withWritSentChanged({
    required bool? writSent,
    IntakeDraft? caseBaseline,
  }) {
    final source = caseBaseline == null
        ? enforcement
        : enforcement.withWritBranchOf(caseBaseline.enforcement);
    final changed = source.withWritSent(isSent: writSent);
    final route = IntakeRoute.of(changed.status, writSent: changed.writSent);
    final keepsSteps = caseBaseline != null;

    return copyWith(
      completedSteps: completedSteps.where(route.contains).toSet(),
      enforcement: changed,
      parties: keepsSteps || route.contains(IntakeStep.parties)
          ? parties
          : const PartiesDraft(),
      writ: keepsSteps || route.contains(IntakeStep.writ)
          ? writ
          : const WritDraft(),
    );
  }

  bool _isBeyond(IntakeStep other) => step.index > other.index;

  IntakeDraft copyWith({
    IntakeStep? step,
    Set<IntakeStep>? completedSteps,
    PartiesDraft? parties,
    List<ChildDraft>? children,
    WritDraft? writ,
    EnforcementDraft? enforcement,
    DebtorDraft? debtor,
    List<Submission>? submissions,
  }) => IntakeDraft(
    step: step ?? this.step,
    completedSteps: completedSteps ?? this.completedSteps,
    parties: parties ?? this.parties,
    children: children ?? this.children,
    writ: writ ?? this.writ,
    enforcement: enforcement ?? this.enforcement,
    debtor: debtor ?? this.debtor,
    submissions: submissions ?? this.submissions,
  );

  Map<String, dynamic> toJson() => _$IntakeDraftToJson(this);

  @override
  List<Object?> get props => [
    step,
    completedSteps,
    parties,
    children,
    writ,
    enforcement,
    debtor,
    submissions,
  ];
}
