import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_route.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поля шага статуса в порядке экрана.
enum StatusField {
  status,

  /// «Вы уже направляли исполнительный лист в ОСП?» — раскрытие при
  /// «не возбуждено» (D84).
  writSent,
}

/// Форма шага «Исполнительное производство» (D73): возбуждено,
/// не возбуждено или окончено; «не знаю» нет — от ответа зависят шаги
/// анкеты. Без выбора «Дальше» не пустит. При «не возбуждено» —
/// раскрытием вопрос о листе ([writSent], D84): от него зависит маршрут,
/// ответ обязателен.
///
/// [applyTo] только ставит статус и ответ. Стирание скрытого при их смене
/// (D47) — `IntakeDraft.withStatusChanged` и `withWritSentChanged`
/// в `SaveIntakeStatusUseCase`.
class StatusForm extends Equatable implements IntakeStepForm<StatusField> {
  const StatusForm({this.status, this.writSent});

  /// Статус из черновика; `unknown` из данных экран не показывает выбранным.
  factory StatusForm.fromDraft(IntakeDraft draft) {
    final status = switch (draft.enforcement.status) {
      EnforcementStatus.unknown || null => null,
      final status => status,
    };

    return StatusForm(
      status: status,
      writSent: status == EnforcementStatus.notOpened
          ? draft.enforcement.writSent
          : null,
    );
  }

  final EnforcementStatus? status;

  /// `null` — о листе не ответили.
  final bool? writSent;

  /// Вопрос о листе — раскрытием под «Не возбуждено».
  bool get showsWritSent => status == EnforcementStatus.notOpened;

  /// Маршрут по тому, что выбрано на экране, — шапка «шаг 1 из M» меняется
  /// сразу при ответе, до «Дальше» (SPEC AG-0048 §2).
  IntakeRoute get route => IntakeRoute.of(status, writSent: writSent);

  /// Выбор статуса: ответ о листе остаётся только при «не возбуждено».
  StatusForm withStatus(EnforcementStatus value) => StatusForm(
    status: value,
    writSent: value == EnforcementStatus.notOpened ? writSent : null,
  );

  StatusForm withWritSent({required bool isSent}) =>
      StatusForm(status: status, writSent: isSent);

  @override
  Map<StatusField, IntakeError> validate({required DateTime today}) => {
    if (status == null) StatusField.status: IntakeError.statusMissing,
    if (showsWritSent && writSent == null)
      StatusField.writSent: IntakeError.writSentMissing,
  };

  @override
  IntakeDraft applyTo(IntakeDraft draft) => switch (status) {
    final status? => draft.copyWith(
      enforcement: draft.enforcement
          .withStatus(status)
          .withWritSent(isSent: showsWritSent ? writSent : null),
    ),
    null => draft,
  };

  @override
  List<Object?> get props => [status, writSent];
}
