import 'dart:async';

import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/failures/auth_failure.dart';
import 'package:auth/domain/services/clock.dart';
import 'package:auth/domain/usecases/resend_code_use_case.dart';
import 'package:auth/domain/usecases/verify_email_use_case.dart';
import 'package:auth/presentation/shared/auth_notice.dart';
import 'package:auth/presentation/shared/countdown.dart';
import 'package:auth/presentation/verify_email/verify_email_args.dart';
import 'package:common_base/bloc.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

part 'verify_email_command.dart';
part 'verify_email_event.dart';
part 'verify_email_state.dart';

/// S1.3: код из письма — ввод, автопроверка, повтор, ошибки, блокировка
/// (SPEC §3).
///
/// Все числа — из ответов сервера: окно повтора (`resend_after_sec`),
/// пауза (`retry_after_sec`), остаток попыток (`attempts_left`). Отсчёты —
/// от дедлайнов по [Clock], а не декрементом: свёрнутое приложение их
/// не задерживает. Клиентского таймера срока жизни кода нет — «код устарел»
/// показывается только по ответу `code_expired`.
class VerifyEmailBloc extends BaseBloc<VerifyEmailEvent, VerifyEmailState>
    with UiCommands<VerifyEmailCommand> {
  VerifyEmailBloc({
    required VerifyEmailArgs args,
    required this._verifyEmail,
    required this._resendCode,
    required this._clock,
  }) : super(VerifyEmailState.initial(args, now: _clock.now())) {
    on<VerifyEmailEvent>(_onEvent);
  }

  /// Шаг отсчётов.
  static const Duration tickPeriod = Duration(seconds: 1);

  final VerifyEmailUseCase _verifyEmail;
  final ResendCodeUseCase _resendCode;
  final Clock _clock;

  StreamSubscription<void>? _ticker;

  Future<void> _onEvent(
    VerifyEmailEvent event,
    Emitter<VerifyEmailState> emit,
  ) async {
    switch (event) {
      case VerifyEmailStartedEvent():
        _syncTicker();
      case VerifyCodeChangedEvent(:final code):
        _onCodeChanged(code, emit);
      case VerifyCodeCompletedEvent():
      case VerifySubmittedEvent():
        await _onSubmitted(emit);
      case VerifyResendRequestedEvent():
        await _onResendRequested(emit);
      case _VerifyTickedEvent():
        _onTicked(emit);
    }
  }

  /// Правка кода снимает ошибку: «Подтвердить» выключена после ошибки,
  /// пока код не изменён (SPEC §3, S1.3-e).
  void _onCodeChanged(String code, Emitter<VerifyEmailState> emit) {
    if (code == state.code) return;

    emit(
      state.copyWith(
        code: code,
        codeError: CodeError.none,
        attemptsLeft: const ValueWrapper<int>(null),
      ),
    );
  }

  /// Шестая цифра — проверка сама (SPEC §3); «Подтвердить» — то же вручную
  /// (после сбоя сети код остаётся в ячейках). Одна проверка в полёте.
  Future<void> _onSubmitted(Emitter<VerifyEmailState> emit) async {
    if (!state.canSubmit) return;

    emit(state.copyWith(phase: VerifyEmailPhase.verifying));

    final result = await _verifyEmail(
      VerifyEmailParams(email: state.email, code: state.code),
    );
    if (isClosed) return;

    result.fold(
      // Фаза остаётся `verifying`: экран уходит, ввод больше не нужен.
      onSuccess: (_) => addUiCommand(const EmailVerifiedCommand()),
      onFailure: (failure) => _onVerifyFailed(failure, emit),
    );
  }

  void _onVerifyFailed(AppFailure failure, Emitter<VerifyEmailState> emit) {
    final entering = state.copyWith(phase: VerifyEmailPhase.entering);

    switch (failure) {
      case CodeInvalidFailure(:final attemptsLeft):
        // Ввод не сбрасывается: человек должен видеть, что набрал.
        emit(
          entering.copyWith(
            codeError: CodeError.invalid,
            attemptsLeft: ValueWrapper(attemptsLeft),
          ),
        );
      case CodeExpiredFailure():
        emit(entering.copyWith(codeError: CodeError.expired));
      case CodeLockedFailure(:final retryAfter):
        _lock(retryAfter, emit);
      default:
        emit(entering);
        addUiCommand(VerifyNoticeCommand(AuthNotice.of(failure)));
    }
  }

  Future<void> _onResendRequested(Emitter<VerifyEmailState> emit) async {
    if (!state.canResend) return;

    emit(state.copyWith(isResending: true));

    final result = await _resendCode(state.email);
    if (isClosed) return;

    result.fold(
      onSuccess: (sent) => _onResent(sent, emit),
      onFailure: (failure) => _onResendFailed(failure, emit),
    );
  }

  /// Новый код гасит прежние: ячейки пустеют, ошибка и блокировка уходят,
  /// отсчёт — заново от ответа. Без тоста (⏳ дизайнер №26).
  void _onResent(EmailSent sent, Emitter<VerifyEmailState> emit) {
    emit(
      state.copyWith(
        phase: VerifyEmailPhase.entering,
        code: '',
        codeError: CodeError.none,
        attemptsLeft: const ValueWrapper<int>(null),
        resendAt: ValueWrapper(_clock.now().add(sent.resendAfter)),
        resendLeft: sent.resendAfter,
        unlockAt: const ValueWrapper<DateTime>(null),
        unlockLeft: Duration.zero,
        isResending: false,
      ),
    );
    addUiCommand(const CodeResetCommand(focus: true));
    _syncTicker();
  }

  void _onResendFailed(AppFailure failure, Emitter<VerifyEmailState> emit) {
    switch (failure) {
      case RateLimitedFailure(:final retryAfter):
        // Отказ — тем же отсчётом повтора, без нового текста (⏳ дизайнер №25).
        emit(
          state.copyWith(
            isResending: false,
            resendAt: ValueWrapper(_clock.now().add(retryAfter)),
            resendLeft: retryAfter,
          ),
        );
        _syncTicker();
      case CodeLockedFailure(:final retryAfter):
        _lock(retryAfter, emit);
      case MailUnavailableFailure():
        emit(state.copyWith(isResending: false));
        addUiCommand(const CodeMailFailedCommand());
      default:
        emit(state.copyWith(isResending: false));
        addUiCommand(ResendNoticeCommand(AuthNotice.of(failure)));
    }
  }

  /// Неверные коды исчерпаны: поле гаснет и пустеет, повтор выключен
  /// до конца паузы с сервера (⏳ дизайнер №23).
  void _lock(Duration retryAfter, Emitter<VerifyEmailState> emit) {
    emit(
      state.copyWith(
        phase: VerifyEmailPhase.locked,
        code: '',
        codeError: CodeError.none,
        attemptsLeft: const ValueWrapper<int>(null),
        unlockAt: ValueWrapper(_clock.now().add(retryAfter)),
        unlockLeft: retryAfter,
        isResending: false,
      ),
    );
    addUiCommand(const CodeResetCommand(focus: false));
    _syncTicker();
  }

  void _onTicked(Emitter<VerifyEmailState> emit) {
    final now = _clock.now();
    final resendAt = state.resendAt;
    final unlockAt = state.unlockAt;

    emit(
      state.copyWith(
        resendLeft: resendAt == null
            ? Duration.zero
            : remainingUntil(resendAt, now),
        unlockLeft: unlockAt == null
            ? Duration.zero
            : remainingUntil(unlockAt, now),
      ),
    );
    _syncTicker();
  }

  /// Таймер идёт, пока хоть один отсчёт не дошёл до нуля.
  void _syncTicker() {
    final isNeeded =
        state.resendLeft > Duration.zero || state.unlockLeft > Duration.zero;

    if (!isNeeded) {
      _stopTicker();

      return;
    }

    _ticker ??= _clock
        .ticks(tickPeriod)
        .listen((_) => add(const _VerifyTickedEvent()));
  }

  void _stopTicker() {
    unawaited(_ticker?.cancel());
    _ticker = null;
  }

  @override
  Future<void> close() {
    _stopTicker();

    return super.close();
  }
}
