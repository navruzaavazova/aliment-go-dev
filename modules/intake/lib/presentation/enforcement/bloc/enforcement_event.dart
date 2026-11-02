part of 'enforcement_bloc.dart';

sealed class EnforcementEvent extends BaseEvent {
  const EnforcementEvent();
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

/// «Проверяли на сайте ФССП?» — «Да · Нет».
final class EnforcementFsspCheckedChangedEvent extends EnforcementEvent {
  const EnforcementFsspCheckedChangedEvent(this.answer);

  final YesNoUnknown answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// Регион выбран на экране выбора или сброшен крестиком (`null`).
final class EnforcementRegionChangedEvent extends EnforcementEvent {
  const EnforcementRegionChangedEvent(this.code);

  final String? code;

  @override
  List<Object?> get props => <Object?>[code];
}

/// Переключатель «По сегодня» у периода долга.
final class EnforcementPeriodToTodayChangedEvent extends EnforcementEvent {
  const EnforcementPeriodToTodayChangedEvent({required this.isToToday});

  final bool isToToday;

  @override
  List<Object?> get props => <Object?>[isToToday];
}

/// «Запрашивали помесячный расчёт?» — «Да · Нет».
final class EnforcementCalcRequestedChangedEvent extends EnforcementEvent {
  const EnforcementCalcRequestedChangedEvent(this.answer);

  final YesNoUnknown answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Вы уже направляли исполнительный лист в ОСП?» — «да» / «нет».
final class EnforcementWritSentChangedEvent extends EnforcementEvent {
  const EnforcementWritSentChangedEvent({required this.isSent});

  final bool isSent;

  @override
  List<Object?> get props => <Object?>[isSent];
}

/// «Каким способом направляли?».
final class EnforcementWritChannelChangedEvent extends EnforcementEvent {
  const EnforcementWritChannelChangedEvent(this.channel);

  final SubmissionChannel channel;

  @override
  List<Object?> get props => <Object?>[channel];
}

/// «По какому основанию окончено?».
final class EnforcementClosedReasonChangedEvent extends EnforcementEvent {
  const EnforcementClosedReasonChangedEvent(this.reason);

  final ClosedReason reason;

  @override
  List<Object?> get props => <Object?>[reason];
}

/// «Терялся ли исполнительный лист?».
final class EnforcementWritLostChangedEvent extends EnforcementEvent {
  const EnforcementWritLostChangedEvent(this.answer);

  final WritLost answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Есть ли на руках постановление об окончании?» — «Да · Нет · Не знаю».
final class EnforcementClosingOrderChangedEvent extends EnforcementEvent {
  const EnforcementClosingOrderChangedEvent(this.answer);

  final YesNoUnknown answer;

  @override
  List<Object?> get props => <Object?>[answer];
}

/// «Дальше».
final class EnforcementSubmittedEvent extends EnforcementEvent {
  const EnforcementSubmittedEvent();
}
