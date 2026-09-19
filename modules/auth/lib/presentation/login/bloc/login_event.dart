part of 'login_bloc.dart';

sealed class LoginEvent extends BaseEvent {
  const LoginEvent();
}

/// Правка почты — как есть, без нормализации: её делает `Email`.
final class LoginEmailChangedEvent extends LoginEvent {
  const LoginEmailChangedEvent(this.email);

  final String email;

  @override
  List<Object?> get props => <Object?>[email];
}

final class LoginPasswordChangedEvent extends LoginEvent {
  const LoginPasswordChangedEvent(this.password);

  final Password password;

  @override
  List<Object?> get props => <Object?>[password];
}

/// «Войти» или «готово» на клавиатуре в поле пароля.
final class LoginSubmittedEvent extends LoginEvent {
  const LoginSubmittedEvent();
}
