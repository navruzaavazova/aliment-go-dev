import 'package:auth/domain/usecases/accept_disclaimer_use_case.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'disclaimer_command.dart';
part 'disclaimer_event.dart';
part 'disclaimer_state.dart';

/// S0: две обязательные отметки, «Принять и продолжить» и «У меня уже есть
/// аккаунт» (SPEC §3, D51). Обе кнопки требуют отметок и записывают
/// согласие; дальше — анкета (первое согласие), старт или вход.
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
        await _onAccepted(DisclaimerExit.proceed, emit);
      case DisclaimerLoginRequestedEvent():
        await _onAccepted(DisclaimerExit.login, emit);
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
  /// любой из кнопок ничего не делает. Успех — экран уходит, нажатая кнопка
  /// остаётся в загрузке.
  Future<void> _onAccepted(
    DisclaimerExit exit,
    Emitter<DisclaimerState> emit,
  ) async {
    if (!state.canAccept) return;

    emit(state.copyWith(accepting: exit));

    final result = await _acceptDisclaimer(const EmptyUseCaseParams());
    if (isClosed) return;

    result.fold(
      onSuccess: (isFirstConsent) => addUiCommand(switch (exit) {
        DisclaimerExit.proceed => DisclaimerDoneCommand(
          isFirstConsent: isFirstConsent,
        ),
        DisclaimerExit.login => const DisclaimerLoginCommand(),
      }),
      onFailure: (_) {
        emit(state.copyWith(clearAccepting: true));
        addUiCommand(const DisclaimerNotSavedCommand());
      },
    );
  }
}
