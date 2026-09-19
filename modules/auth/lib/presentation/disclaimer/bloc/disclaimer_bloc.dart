import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'disclaimer_command.dart';
part 'disclaimer_event.dart';
part 'disclaimer_state.dart';

/// S0: две обязательные отметки и «Принять и продолжить» (SPEC §3).
///
/// Отметки живут только в стейте: до принятия целиком они никуда
/// не сохраняются и между запусками не переживают (SPEC §3, S0).
class DisclaimerBloc extends BaseBloc<DisclaimerEvent, DisclaimerState>
    with UiCommands<DisclaimerCommand> {
  DisclaimerBloc({required this._acceptDisclaimer})
    : super(const DisclaimerState()) {
    on<DisclaimerEvent>(_onEvent);
  }

  final AcceptDisclaimerUseCase _acceptDisclaimer;

  Future<void> _onEvent(
    DisclaimerEvent event,
    Emitter<DisclaimerState> emit,
  ) async {
    switch (event) {
      case DisclaimerCheckToggledEvent():
        _onCheckToggled(event, emit);
      case DisclaimerAcceptedEvent():
        await _onAccepted(emit);
    }
  }

  void _onCheckToggled(
    DisclaimerCheckToggledEvent event,
    Emitter<DisclaimerState> emit,
  ) => emit(switch (event.check) {
    DisclaimerCheck.notLawyer => state.copyWith(
      understandsNotLawyer: event.isChecked,
    ),
    DisclaimerCheck.adultClaimant => state.copyWith(
      isAdultClaimant: event.isChecked,
    ),
  });

  /// Один запрос в полёте: пока согласие пишется, повторное нажатие
  /// ничего не делает. Успех — экран уходит, кнопка остаётся в загрузке.
  Future<void> _onAccepted(Emitter<DisclaimerState> emit) async {
    if (!state.canAccept) return;

    emit(state.copyWith(isAccepting: true));

    final result = await _acceptDisclaimer(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (_) => addUiCommand(const DisclaimerDoneCommand()),
      onFailure: (_) {
        emit(state.copyWith(isAccepting: false));
        addUiCommand(const DisclaimerNotSavedCommand());
      },
    );
  }
}
