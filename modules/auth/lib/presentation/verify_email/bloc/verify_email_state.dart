part of 'verify_email_bloc.dart';

enum VerifyEmailPhase {
  /// Ждём цифры.
  entering,

  /// Код на проверке: ячейки как есть, ввод не проходит.
  verifying,

  /// Неверные коды исчерпаны: поле выключено, пока не придёт новый код.
  locked,
}

/// Что не так с введённым кодом.
enum CodeError {
  none,

  /// Код не подошёл (SPEC §5).
  invalid,

  /// Срок кода истёк или активного кода нет (⏳ дизайнер №24).
  expired,
}

/// Состояние S1.3.
class VerifyEmailState extends Equatable {
  const VerifyEmailState({
    required this.email,
    this.code = '',
    this.phase = VerifyEmailPhase.entering,
    this.codeError = CodeError.none,
    this.attemptsLeft,
    this.resendAt,
    this.resendLeft = Duration.zero,
    this.unlockAt,
    this.unlockLeft = Duration.zero,
    this.isResending = false,
  });

  /// Начальное состояние: отсчёт повтора — от окна из ответа сервера,
  /// дедлайн ставится сразу от [now].
  factory VerifyEmailState.initial(
    VerifyEmailArgs args, {
    required DateTime now,
  }) => VerifyEmailState(
    email: args.email,
    resendAt: now.add(args.resendAfter),
    resendLeft: args.resendAfter,
  );

  /// Длина кода — шесть цифр (контракт, `VerifyEmailRequest.code`).
  static const int codeLength = 6;

  final Email email;
  final String code;
  final VerifyEmailPhase phase;
  final CodeError codeError;

  /// Сколько попыток осталось после неверного кода — с сервера; на экране
  /// пока не выводится: текста для него в пакете нет.
  final int? attemptsLeft;

  /// Когда снова можно запросить код и остаток до этого.
  final DateTime? resendAt;
  final Duration resendLeft;

  /// Конец блокировки и остаток до него.
  final DateTime? unlockAt;
  final Duration unlockLeft;

  /// Повтор кода в полёте.
  final bool isResending;

  bool get isVerifying => phase == VerifyEmailPhase.verifying;

  bool get isLocked => phase == VerifyEmailPhase.locked;

  bool get hasError => codeError != CodeError.none;

  bool get isCodeComplete => code.length == codeLength;

  /// Отсчёт до повтора ещё идёт.
  bool get isResendCountingDown => resendLeft > Duration.zero;

  /// Блокировка ещё идёт.
  bool get isLockCountingDown => unlockLeft > Duration.zero;

  /// Минуты до конца блокировки — для текста, вверх.
  int get lockMinutesLeft => wholeMinutesUp(unlockLeft);

  /// «Подтвердить»: шесть цифр, без ошибки, не в полёте и не в блокировке.
  bool get canSubmit =>
      phase == VerifyEmailPhase.entering &&
      isCodeComplete &&
      !hasError &&
      !isResending;

  /// Повтор: отсчёт и блокировка кончились, ничего не в полёте.
  bool get canResend =>
      !isResending &&
      !isVerifying &&
      !isResendCountingDown &&
      !isLockCountingDown;

  VerifyEmailState copyWith({
    String? code,
    VerifyEmailPhase? phase,
    CodeError? codeError,
    ValueWrapper<int>? attemptsLeft,
    ValueWrapper<DateTime>? resendAt,
    Duration? resendLeft,
    ValueWrapper<DateTime>? unlockAt,
    Duration? unlockLeft,
    bool? isResending,
  }) => VerifyEmailState(
    email: email,
    code: code ?? this.code,
    phase: phase ?? this.phase,
    codeError: codeError ?? this.codeError,
    attemptsLeft: attemptsLeft == null ? this.attemptsLeft : attemptsLeft.value,
    resendAt: resendAt == null ? this.resendAt : resendAt.value,
    resendLeft: resendLeft ?? this.resendLeft,
    unlockAt: unlockAt == null ? this.unlockAt : unlockAt.value,
    unlockLeft: unlockLeft ?? this.unlockLeft,
    isResending: isResending ?? this.isResending,
  );

  @override
  List<Object?> get props => <Object?>[
    email,
    code,
    phase,
    codeError,
    attemptsLeft,
    resendAt,
    resendLeft,
    unlockAt,
    unlockLeft,
    isResending,
  ];
}
