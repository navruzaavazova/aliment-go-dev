part of 'login_bloc.dart';

sealed class LoginCommand extends UiCommand {
  const LoginCommand();
}

/// Вход удался — список дел.
final class LoginSucceededCommand extends LoginCommand {
  const LoginSucceededCommand();
}

/// Почта не подтверждена, код уже отправлен — на S1.3.
final class LoginEmailNotVerifiedCommand extends LoginCommand {
  const LoginEmailNotVerifiedCommand(this.args);

  final VerifyEmailArgs args;
}

/// Письмо с кодом не ушло.
final class LoginMailFailedCommand extends LoginCommand {
  const LoginMailFailedCommand();
}

/// Тост: нет сети или «Не удалось войти».
final class LoginNoticeCommand extends LoginCommand {
  const LoginNoticeCommand(this.notice);

  final AuthNotice notice;
}
