part of 'password_reset_bloc.dart';

sealed class PasswordResetEvent extends BaseEvent {
  const PasswordResetEvent();
}

final class PasswordResetEmailChangedEvent extends PasswordResetEvent {
  const PasswordResetEmailChangedEvent(this.email);

  final String email;

  @override
  List<Object?> get props => <Object?>[email];
}

/// «Отправить ссылку».
final class PasswordResetSubmittedEvent extends PasswordResetEvent {
  const PasswordResetSubmittedEvent();
}

/// Тик отсчёта до следующей ссылки.
final class _PasswordResetTickedEvent extends PasswordResetEvent {
  const _PasswordResetTickedEvent();
}
