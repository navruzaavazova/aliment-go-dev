part of 'enforcement_bloc.dart';

sealed class EnforcementEvent extends BaseEvent {
  const EnforcementEvent();
}

/// «Возбуждено · Не возбуждено · Окончено».
final class EnforcementStatusChangedEvent extends EnforcementEvent {
  const EnforcementStatusChangedEvent(this.status);

  final EnforcementStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}

final class EnforcementTextChangedEvent extends EnforcementEvent {
  const EnforcementTextChangedEvent(this.field, this.text);

  final EnforcementField field;
  final String text;

  @override
  List<Object?> get props => <Object?>[field, text];
}

/// «Не знаю» или «Ввести» у начальника ОСП.
final class EnforcementOspHeadUnknownChangedEvent extends EnforcementEvent {
  const EnforcementOspHeadUnknownChangedEvent({required this.isUnknown});

  final bool isUnknown;

  @override
  List<Object?> get props => <Object?>[isUnknown];
}

/// «Точная · Примерная».
final class EnforcementDebtApproximateChangedEvent extends EnforcementEvent {
  const EnforcementDebtApproximateChangedEvent({required this.isApproximate});

  final bool isApproximate;

  @override
  List<Object?> get props => <Object?>[isApproximate];
}

/// «Есть постановление о расчёте задолженности?» — «Да · Нет · Не знаю».
final class EnforcementCalcOrderChangedEvent extends EnforcementEvent {
  const EnforcementCalcOrderChangedEvent(this.answer);

  final YesNoUnknown answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Дальше».
final class EnforcementSubmittedEvent extends EnforcementEvent {
  const EnforcementSubmittedEvent();
}
