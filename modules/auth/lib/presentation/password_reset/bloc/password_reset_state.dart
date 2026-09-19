part of 'password_reset_bloc.dart';

enum PasswordResetStatus {
  idle,

  /// Запрос в полёте: кнопка в загрузке, поле не правится.
  sending,
}

/// Состояние S1.5.
class PasswordResetState extends Equatable {
  const PasswordResetState({
    required this.email,
    this.status = PasswordResetStatus.idle,
    this.isEmailInvalid = false,
    this.retryAt,
    this.retryLeft = Duration.zero,
  });

  /// Почта как введена — сначала та, что была на входе.
  final String email;

  final PasswordResetStatus status;

  /// Нажали с нераспознанным адресом.
  final bool isEmailInvalid;

  /// Когда можно отправить ссылку снова и остаток до этого.
  final DateTime? retryAt;
  final Duration retryLeft;

  bool get isSending => status == PasswordResetStatus.sending;

  bool get isCountingDown => retryLeft > Duration.zero;

  bool get canSubmit =>
      email.trim().isNotEmpty && !isSending && !isCountingDown;

  PasswordResetState copyWith({
    String? email,
    PasswordResetStatus? status,
    bool? isEmailInvalid,
    ValueWrapper<DateTime>? retryAt,
    Duration? retryLeft,
  }) => PasswordResetState(
    email: email ?? this.email,
    status: status ?? this.status,
    isEmailInvalid: isEmailInvalid ?? this.isEmailInvalid,
    retryAt: retryAt == null ? this.retryAt : retryAt.value,
    retryLeft: retryLeft ?? this.retryLeft,
  );

  @override
  List<Object?> get props => <Object?>[
    email,
    status,
    isEmailInvalid,
    retryAt,
    retryLeft,
  ];
}
