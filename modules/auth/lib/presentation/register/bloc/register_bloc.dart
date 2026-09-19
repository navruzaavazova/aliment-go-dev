import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:auth/domain/entities/password_rules.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/usecases/read_registration_draft_use_case.dart';
import 'package:auth/domain/usecases/register_use_case.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'register_command.dart';
part 'register_event.dart';
part 'register_state.dart';

/// S1.2: почта, пароль с правилами, согласие, «Создать аккаунт» (SPEC §3).
///
/// Почта из черновика подставляется при открытии (SPEC §6), если человек
/// ещё ничего не ввёл. Почта занята — ошибка на поле, кнопка гаснет до правки.
class RegisterBloc extends BaseBloc<RegisterEvent, RegisterState>
    with UiCommands<RegisterCommand> {
  RegisterBloc({required this._readDraft, required this._register})
    : super(const RegisterState()) {
    on<RegisterEvent>(_onEvent);
  }

  final ReadRegistrationDraftUseCase _readDraft;
  final RegisterUseCase _register;

  Future<void> _onEvent(
    RegisterEvent event,
    Emitter<RegisterState> emit,
  ) async {
    switch (event) {
      case RegisterStartedEvent():
        await _onStarted(emit);
      case RegisterEmailChangedEvent(:final email):
        emit(state.copyWith(email: email, emailError: RegisterEmailError.none));
      case RegisterEmailFocusLostEvent():
        _onEmailFocusLost(emit);
      case RegisterPasswordChangedEvent(:final password):
        emit(state.copyWith(password: password));
      case RegisterPolicyToggledEvent(:final isAccepted):
        emit(state.copyWith(isPolicyAccepted: isAccepted));
      case RegisterSubmittedEvent():
        await _onSubmitted(emit);
    }
  }

  Future<void> _onStarted(Emitter<RegisterState> emit) async {
    final result = await _readDraft(const EmptyUseCaseParams());
    if (isClosed) return;

    final draft = result.fold(
      onFailure: (_) => null,
      onSuccess: (email) => email,
    );
    // Черновик пришёл позже, чем человек начал печатать, — его ввод главнее.
    if (draft == null || state.email.isNotEmpty) return;

    emit(state.copyWith(email: draft.value));
    addUiCommand(RegisterEmailRestoredCommand(draft.value));
  }

  /// Кнопка гаснет, пока адрес не распознан; почему — говорит ошибка
  /// под полем, когда человек из него ушёл, а не на каждой букве.
  void _onEmailFocusLost(Emitter<RegisterState> emit) {
    if (state.email.trim().isEmpty || state.isEmailValid) return;

    emit(state.copyWith(emailError: RegisterEmailError.invalid));
  }

  Future<void> _onSubmitted(Emitter<RegisterState> emit) async {
    final email = Email.tryParse(state.email);
    if (!state.canSubmit || email == null) return;

    emit(state.copyWith(status: RegisterStatus.submitting));

    final result = await _register(
      RegisterParams(email: email, password: state.password),
    );
    if (isClosed) return;

    // Регистрация остаётся под S1.3 в стеке: «назад» вернёт на неё,
    // поэтому статус снимается и при успехе.
    emit(state.copyWith(status: RegisterStatus.idle));

    result.fold(
      onSuccess: (sent) => addUiCommand(
        RegisterCodeSentCommand(
          VerifyEmailArgs(email: email, resendAfter: sent.resendAfter),
        ),
      ),
      onFailure: (failure) => _onFailed(failure, emit),
    );
  }

  void _onFailed(AppFailure failure, Emitter<RegisterState> emit) {
    switch (failure) {
      case EmailTakenFailure():
        emit(state.copyWith(emailError: RegisterEmailError.taken));
      case MailUnavailableFailure():
        addUiCommand(const RegisterMailFailedCommand());
      default:
        addUiCommand(RegisterNoticeCommand(AuthNotice.of(failure)));
    }
  }
}
