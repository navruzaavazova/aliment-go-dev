import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Зачем открыта анкета (D84).
///
/// - [IntakeNewCase] — новое дело: черновик один на устройство в
///   `SecureStorage`, снимок уходит фоном на каждом шаге (D45, D68), после
///   последнего шага — ситуация без дела (S5 `pending`).
/// - [IntakeCaseEdit] — анкета готового дела со сменой статуса с S8
///   («Изменить статус на «Не возбуждено»», К-35 в): черновик в памяти,
///   заполнен из дела, на сервер — один патч в конце маршрута, затем S5
///   по делу.
sealed class IntakeTarget extends Equatable {
  const IntakeTarget();

  /// Новое дело — все входы, кроме смены статуса с S8.
  static const IntakeTarget newCase = IntakeNewCase();

  /// Статусы шага 1 по порядку чипов (D73); «не знаю» нет — от ответа
  /// зависят шаги анкеты.
  static const List<EnforcementStatus> allStatuses = <EnforcementStatus>[
    EnforcementStatus.active,
    EnforcementStatus.notOpened,
    EnforcementStatus.closed,
  ];

  /// Статусы, которые можно выбрать на шаге 1.
  List<EnforcementStatus> get statuses;

  /// Имя скоупа DI анкеты: правка готового дела не делит скоуп с анкетой
  /// нового дела — у неё свой черновик и своя отправка.
  String get scopeKey;
}

/// Анкета нового дела.
final class IntakeNewCase extends IntakeTarget {
  const IntakeNewCase();

  @override
  String get scopeKey => 'newCase';

  @override
  List<EnforcementStatus> get statuses => IntakeTarget.allStatuses;

  @override
  List<Object?> get props => const <Object?>[];
}

/// Анкета готового дела [caseId]: статус производства меняется на [status]
/// (сейчас — только «Не возбуждено», `PlanStep.switch_status`).
/// [caseTitle] — подзаголовок S5 после анкеты.
final class IntakeCaseEdit extends IntakeTarget {
  const IntakeCaseEdit({
    required this.caseId,
    required this.caseTitle,
    this.status = EnforcementStatus.notOpened,
  });

  final String caseId;
  final String caseTitle;
  final EnforcementStatus status;

  @override
  String get scopeKey => 'caseEdit';

  /// Только целевой статус (D84, ревью AG-0048): кнопка на S8 обещает одно
  /// направление, а другой статус открыл бы шаги S4.6 и подач, которые
  /// патч правки не шлёт.
  @override
  List<EnforcementStatus> get statuses => <EnforcementStatus>[status];

  @override
  List<Object?> get props => <Object?>[caseId, caseTitle, status];
}
