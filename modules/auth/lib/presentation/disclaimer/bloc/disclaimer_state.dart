part of 'disclaimer_bloc.dart';

/// Куда S0 уходит после согласия.
enum DisclaimerExit {
  /// «Принять и продолжить».
  proceed,

  /// «У меня уже есть аккаунт».
  login,
}

/// Состояние S0.
class DisclaimerState extends Equatable {
  const DisclaimerState({
    this.understandsNotLawyer = false,
    this.isAdultClaimant = false,
    this.accepting,
  });

  final bool understandsNotLawyer;
  final bool isAdultClaimant;

  /// Согласие пишется на устройство — по нажатию этой кнопки.
  final DisclaimerExit? accepting;

  bool get isAccepting => accepting != null;

  /// Кнопки активны, только когда отмечены обе строки (SPEC §3, S0).
  bool get canAccept => understandsNotLawyer && isAdultClaimant && !isAccepting;

  DisclaimerState copyWith({
    bool? understandsNotLawyer,
    bool? isAdultClaimant,
    DisclaimerExit? accepting,
    bool clearAccepting = false,
  }) => DisclaimerState(
    understandsNotLawyer: understandsNotLawyer ?? this.understandsNotLawyer,
    isAdultClaimant: isAdultClaimant ?? this.isAdultClaimant,
    accepting: clearAccepting ? null : accepting ?? this.accepting,
  );

  @override
  List<Object?> get props => <Object?>[
    understandsNotLawyer,
    isAdultClaimant,
    accepting,
  ];
}
