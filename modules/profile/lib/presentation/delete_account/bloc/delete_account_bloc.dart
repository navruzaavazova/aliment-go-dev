import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:profile/domain/failures/account_failure.dart';
import 'package:profile/domain/usecases/delete_account_use_case.dart';

part 'delete_account_command.dart';
part 'delete_account_event.dart';
part 'delete_account_state.dart';

/// Удаление аккаунта, шаг 2 (SPEC AG-0032 §5).
///
/// - «Удалить навсегда» неактивна при пустом поле; на время запроса —
///   загрузка, поле и «закрыть» неактивны.
/// - `400 invalid_password` — ошибка под полем, введённое остаётся;
///   `429` — то же место, минуты — вверх до целой (⏳ Q67 Д-120).
/// - Нет сети — тост «Нет сети», 5xx — тост с «Повторить»; экран остаётся.
/// - `204` — аккаунт забыт на устройстве, на гостевой S2.
class DeleteAccountBloc extends BaseBloc<DeleteAccountEvent, DeleteAccountState>
    with UiCommands<DeleteAccountCommand> {
  DeleteAccountBloc({required this._email, required this._delete})
    : super(const DeleteAccountState()) {
    on<DeleteAccountPasswordChanged>(
      (event, emit) => emit(
        state.copyWith(
          password: event.password,
          error: DeleteAccountError.none,
        ),
      ),
    );
    on<DeleteAccountSubmitted>(_onSubmitted, transformer: droppable());
    on<DeleteAccountCloseTapped>((_, _) => _close());
    on<DeleteAccountForgotTapped>((_, _) => _forgot());
  }

  final String _email;
  final DeleteAccountUseCase _delete;

  void _close() {
    if (!state.isSubmitting) addUiCommand(const DeleteAccountCloseCommand());
  }

  void _forgot() {
    if (!state.isSubmitting) {
      addUiCommand(DeleteAccountOpenResetCommand(_email));
    }
  }

  Future<void> _onSubmitted(
    DeleteAccountSubmitted event,
    Emitter<DeleteAccountState> emit,
  ) async {
    if (!state.canSubmit) return;

    emit(state.copyWith(isSubmitting: true, error: DeleteAccountError.none));
    final result = await _delete(state.password);
    if (isClosed) return;

    result.fold(
      onSuccess: (_) => addUiCommand(const DeleteAccountDoneCommand()),
      onFailure: (failure) {
        emit(state.copyWith(isSubmitting: false));
        switch (failure) {
          case InvalidPasswordFailure():
            emit(state.copyWith(error: DeleteAccountError.invalidPassword));
          case AccountRateLimitedFailure(:final retryAfter):
            emit(
              state.copyWith(
                error: DeleteAccountError.rateLimited,
                retryMinutes: _minutes(retryAfter),
              ),
            );
          case NoConnectionFailure():
            addUiCommand(const DeleteAccountOfflineCommand());
          // 401 — вход «Сеанс закончился» (AG-0031).
          case UnauthorizedFailure() || RequestCancelledFailure():
            break;
          default:
            addUiCommand(const DeleteAccountFailedCommand());
        }
      },
    );
  }

  /// Вверх до целой минуты и не меньше одной: «через 0 минут» — неправда.
  static int _minutes(Duration retryAfter) {
    final seconds = retryAfter.inSeconds;
    final minutes =
        (seconds + Duration.secondsPerMinute - 1) ~/ Duration.secondsPerMinute;

    return minutes < 1 ? 1 : minutes;
  }
}
