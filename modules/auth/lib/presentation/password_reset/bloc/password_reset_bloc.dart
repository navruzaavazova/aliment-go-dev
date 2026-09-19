import 'dart:async';

import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:auth/domain/usecases/request_password_reset_use_case.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/shared/countdown.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'password_reset_command.dart';
part 'password_reset_event.dart';
part 'password_reset_state.dart';

/// S1.5: почта (с входа) и «Отправить ссылку» (SPEC §3).
///
/// Результат показывает диалог роутера: ссылка ушла — S1.5-ok, почта
/// не ответила — S1.5-err. Существование аккаунта не раскрывается — ответ
/// сервера один для любой валидной почты. Повтор не чаще окна с сервера:
/// кнопка выключена до конца отсчёта (⏳ дизайнер №33).
class PasswordResetBloc extends BaseBloc<PasswordResetEvent, PasswordResetState>
    with UiCommands<PasswordResetCommand> {
  PasswordResetBloc({
    required String email,
    required this._requestReset,
    required this._clock,
  }) : super(PasswordResetState(email: email)) {
    on<PasswordResetEvent>(_onEvent);
  }

  /// Шаг отсчёта.
  static const Duration tickPeriod = Duration(seconds: 1);

  final RequestPasswordResetUseCase _requestReset;
  final Clock _clock;

  StreamSubscription<void>? _ticker;

  Future<void> _onEvent(
    PasswordResetEvent event,
    Emitter<PasswordResetState> emit,
  ) async {
    switch (event) {
      case PasswordResetEmailChangedEvent(:final email):
        emit(state.copyWith(email: email, isEmailInvalid: false));
      case PasswordResetSubmittedEvent():
        await _onSubmitted(emit);
      case _PasswordResetTickedEvent():
        _onTicked(emit);
    }
  }

  /// Кнопка активна при непустом поле; формат — по нажатию
  /// (⏳ дизайнер №36).
  Future<void> _onSubmitted(Emitter<PasswordResetState> emit) async {
    if (!state.canSubmit) return;

    final email = Email.tryParse(state.email);
    if (email == null) {
      emit(state.copyWith(isEmailInvalid: true));

      return;
    }

    emit(state.copyWith(status: PasswordResetStatus.sending));

    final result = await _requestReset(email);
    if (isClosed) return;

    emit(state.copyWith(status: PasswordResetStatus.idle));

    result.fold(
      // После диалога экран закрывается (SPEC §2), поэтому паузы до повтора
      // здесь не заводим — окно повтора держит сервер (`rate_limited`).
      onSuccess: (_) => addUiCommand(LinkSentCommand(email.value)),
      onFailure: (failure) => _onFailed(failure, emit),
    );
  }

  void _onFailed(AppFailure failure, Emitter<PasswordResetState> emit) {
    switch (failure) {
      case RateLimitedFailure(:final retryAfter):
        _startCountdown(retryAfter, emit);
      case MailUnavailableFailure():
        addUiCommand(const ResetMailFailedCommand());
      default:
        addUiCommand(ResetNoticeCommand(AuthNotice.of(failure)));
    }
  }

  void _startCountdown(Duration duration, Emitter<PasswordResetState> emit) {
    emit(
      state.copyWith(
        retryAt: ValueWrapper(_clock.now().add(duration)),
        retryLeft: duration,
      ),
    );
    _syncTicker();
  }

  void _onTicked(Emitter<PasswordResetState> emit) {
    final retryAt = state.retryAt;
    final left = retryAt == null
        ? Duration.zero
        : remainingUntil(retryAt, _clock.now());

    emit(
      state.copyWith(
        retryLeft: left,
        retryAt: left == Duration.zero
            ? const ValueWrapper<DateTime>(null)
            : null,
      ),
    );
    _syncTicker();
  }

  void _syncTicker() {
    if (state.retryLeft == Duration.zero) {
      unawaited(_ticker?.cancel());
      _ticker = null;

      return;
    }

    _ticker ??= _clock
        .ticks(tickPeriod)
        .listen((_) => add(const _PasswordResetTickedEvent()));
  }

  @override
  Future<void> close() {
    unawaited(_ticker?.cancel());
    _ticker = null;

    return super.close();
  }
}
