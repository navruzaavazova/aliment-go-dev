import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/child_draft.dart';
import 'package:intake/domain/entities/debtor_draft.dart';
import 'package:intake/domain/entities/enforcement_draft.dart';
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
    this.step = IntakeStep.parties,
    this.completedSteps = const {},
    this.parties = const PartiesDraft(),
    this.children = const [],
    this.writ = const WritDraft(),
    this.enforcement = const EnforcementDraft(),
    this.debtor = const DebtorDraft(),
    this.submissions = const [],
  });

  factory IntakeDraft.fromJson(Map<String, dynamic> json) =>
      _$IntakeDraftFromJson(json);

  /// Где человек остановился — сюда он вернётся после перезапуска.
  @JsonKey(unknownEnumValue: IntakeStep.parties)
  final IntakeStep step;

  /// Пройденные шаги — по ним собирается патч (D44): непройденный шаг ключей
  /// не даёт, на пройденном незаполненное уходит `null`.
  ///
  /// Не выводится из [step]: указатель едет назад, когда человек возвращается
  /// на прошлый шаг, а пройденный шаг пройденным и остаётся. Хранилище
  /// объединяет набор с уже сохранённым — сузить его нельзя.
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

  /// Шаг, на котором анкета откроется. Обычно [step], но два возврата:
  /// - сумма долга (AG-0024, ответ клиента 17) и регион (D67, ответ
  ///   клиента 3.2) обязательны, и черновик, сохранённый дальше S4.4 без
  ///   них (дело до AG-0024 или AG-0028), открывается на S4.4 — иначе
  ///   «Готово» на S4.5 увело бы дело дальше без них;
  /// - черновик, сохранённый дальше S4.6, когда шага ещё не было (до
  ///   AG-0025), открывается на S4.6 — иначе вопросы группы 1 ушли бы в S7
  ///   и не поместились бы в лимит хода (D64). Шаг пройден — возврата нет,
  ///   даже если он пуст: обязательных полей в нём нет.
  ///
  /// Сначала S4.4: с него «Дальше» и так ведёт на S4.6.
  IntakeStep get resumeStep {
    if (_isBeyond(IntakeStep.enforcement) &&
        (enforcement.debtAmount == null || enforcement.region == null)) {
      return IntakeStep.enforcement;
    }
    if (_isBeyond(IntakeStep.debtor) && !isCompleted(IntakeStep.debtor)) {
      return IntakeStep.debtor;
    }

    return step;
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
