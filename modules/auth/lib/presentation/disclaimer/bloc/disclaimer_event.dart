part of 'disclaimer_bloc.dart';

/// Отметки S0.
enum DisclaimerCheck {
  /// «Понимаю, что приложение не заменяет юриста».
  notLawyer,

  /// «Мне есть 18 лет, я взыскатель алиментов».
  adultClaimant,
}

sealed class DisclaimerEvent extends BaseEvent {
  const DisclaimerEvent();
}

/// Отметку поставили или сняли.
final class DisclaimerCheckToggledEvent extends DisclaimerEvent {
  const DisclaimerCheckToggledEvent(this.check, {required this.isChecked});

  final DisclaimerCheck check;
  final bool isChecked;

  @override
  List<Object?> get props => <Object?>[check, isChecked];
}

/// «Принять и продолжить».
final class DisclaimerAcceptedEvent extends DisclaimerEvent {
  const DisclaimerAcceptedEvent();
}

/// «У меня уже есть аккаунт» — принять согласие и на вход (D51).
final class DisclaimerLoginRequestedEvent extends DisclaimerEvent {
  const DisclaimerLoginRequestedEvent();
}
