import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_step_form.dart';

/// Поле шага статуса — одно.
enum StatusField { status }

/// Форма шага «Исполнительное производство» (D73): возбуждено,
/// не возбуждено или окончено; «не знаю» нет — от ответа зависят шаги
/// анкеты. Без выбора «Дальше» не пустит.
///
/// [applyTo] только ставит статус. Стирание скрытого при смене статуса
/// (D47) — `IntakeDraft.withStatusChanged` в `SaveIntakeStatusUseCase`.
class StatusForm extends Equatable implements IntakeStepForm<StatusField> {
  const StatusForm({this.status});

  /// Статус из черновика; `unknown` из данных экран не показывает выбранным.
  factory StatusForm.fromDraft(IntakeDraft draft) => StatusForm(
    status: switch (draft.enforcement.status) {
      EnforcementStatus.unknown || null => null,
      final status => status,
    },
  );

  /// Чипы по порядку.
  static const List<EnforcementStatus> statuses = <EnforcementStatus>[
    EnforcementStatus.active,
    EnforcementStatus.notOpened,
    EnforcementStatus.closed,
  ];

  final EnforcementStatus? status;

  @override
  Map<StatusField, IntakeError> validate({required DateTime today}) => {
    if (status == null) StatusField.status: IntakeError.statusMissing,
  };

  @override
  IntakeDraft applyTo(IntakeDraft draft) => switch (status) {
    final status? => draft.copyWith(
      enforcement: draft.enforcement.withStatus(status),
    ),
    null => draft,
  };

  @override
  List<Object?> get props => [status];
}
