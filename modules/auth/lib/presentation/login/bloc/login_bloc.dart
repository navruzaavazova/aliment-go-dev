import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/login_use_case.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:tokens/tokens.dart';

part 'login_command.dart';
part 'login_event.dart';
part 'login_state.dart';

/// S1.1: почта и пароль, «Войти» (SPEC §3).
///
/// Ответ сервера решает, что дальше (SPEC §3, правила ошибок входа):
/// неверная пара — ошибка на поле пароля (S1.1-e), почта не подтверждена —
/// S1.3 без ошибки, письмо не ушло — диалог, сеть и прочее — тост.
/// Введённое не сбрасывается никогда.
class LoginBloc extends BaseBloc<LoginEvent, LoginState>
    with UiCommands<LoginCommand> {
  LoginBloc({required this._login}) : super(const LoginState()) {
    on<LoginEvent>(_onEvent);
  }

  final LoginUseCase _login;

  Future<void> _onEvent(LoginEvent event, Emitter<LoginState> emit) async {
    switch (event) {
      case LoginEmailChangedEvent(:final email):
        // Любая правка выводит из S1.1-e (⏳ дизайнер №16).
        emit(
          state.copyWith(
            email: email,
            isEmailInvalid: false,
            hasCredentialsError: false,
          ),
        );
      case LoginPasswordChangedEvent(:final password):
        emit(state.copyWith(password: password, hasCredentialsError: false));
      case LoginSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  /// Формат почты — по нажатию (⏳ дизайнер №15): пока человек печатает,
  /// ошибкой его не дёргаем. Один запрос в полёте.
  Future<void> _onSubmitted(Emitter<LoginState> emit) async {
    if (!state.canSubmit) return;

    final email = Email.tryParse(state.email);
    if (email == null) {
      emit(state.copyWith(isEmailInvalid: true));

      return;
    }

    emit(state.copyWith(status: LoginStatus.submitting));

    final result = await _login(
      LoginParams(email: email, password: state.password),
    );
    if (isClosed) return;

    result.fold(
      // Статус остаётся `submitting`: экран уходит, второй вход не нужен.
      onSuccess: (previous) => addUiCommand(
        LoginSucceededCommand(
          resumesSession: previous == PreviousSession.resumed,
        ),
      ),
      onFailure: (failure) => _onFailed(failure, email, emit),
    );
  }

  void _onFailed(AppFailure failure, Email email, Emitter<LoginState> emit) {
    final idle = state.copyWith(status: LoginStatus.idle);

    switch (failure) {
      case InvalidCredentialsFailure():
        emit(idle.copyWith(hasCredentialsError: true));
      case EmailNotVerifiedFailure(:final resendAfter):
        emit(idle);
        addUiCommand(
          LoginEmailNotVerifiedCommand(
            VerifyEmailArgs(email: email, resendAfter: resendAfter),
          ),
        );
      case MailUnavailableFailure():
        emit(idle);
        addUiCommand(const LoginMailFailedCommand());
      default:
        emit(idle);
        addUiCommand(LoginNoticeCommand(AuthNotice.of(failure)));
    }
  }
}
