part of 'disclaimer_bloc.dart';

/// Состояние S0.
class DisclaimerState extends Equatable {
  const DisclaimerState({
    this.understandsNotLawyer = false,
    this.isAdultClaimant = false,
    this.isAccepting = false,
  });

  final bool understandsNotLawyer;
  final bool isAdultClaimant;

  /// Согласие пишется на устройство.
  final bool isAccepting;

  /// Кнопка активна, только когда отмечены обе строки (SPEC §3, S0).
  bool get canAccept => understandsNotLawyer && isAdultClaimant && !isAccepting;

  DisclaimerState copyWith({
    bool? understandsNotLawyer,
    bool? isAdultClaimant,
    bool? isAccepting,
  }) => DisclaimerState(
    understandsNotLawyer: understandsNotLawyer ?? this.understandsNotLawyer,
    isAdultClaimant: isAdultClaimant ?? this.isAdultClaimant,
    isAccepting: isAccepting ?? this.isAccepting,
  );

  @override
  List<Object?> get props => <Object?>[
    understandsNotLawyer,
    isAdultClaimant,
    isAccepting,
  ];
}
