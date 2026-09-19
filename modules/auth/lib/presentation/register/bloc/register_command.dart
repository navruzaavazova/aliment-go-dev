part of 'register_bloc.dart';

sealed class RegisterCommand extends UiCommand {
  const RegisterCommand();
}

/// Почта из черновика — в поле.
final class RegisterEmailRestoredCommand extends RegisterCommand {
  const RegisterEmailRestoredCommand(this.email);

  final String email;
}

/// Аккаунт создан неподтверждённым, код ушёл — на S1.3.
final class RegisterCodeSentCommand extends RegisterCommand {
  const RegisterCodeSentCommand(this.args);

  final VerifyEmailArgs args;
}

/// Письмо с кодом не ушло.
final class RegisterMailFailedCommand extends RegisterCommand {
  const RegisterMailFailedCommand();
}

/// Тост: нет сети или сервер не ответил.
final class RegisterNoticeCommand extends RegisterCommand {
  const RegisterNoticeCommand(this.notice);

  final AuthNotice notice;
}
