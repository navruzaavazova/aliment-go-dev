part of 'password_reset_bloc.dart';

sealed class PasswordResetCommand extends UiCommand {
  const PasswordResetCommand();
}

/// Ссылка ушла — S1.5-ok с адресом.
final class LinkSentCommand extends PasswordResetCommand {
  const LinkSentCommand(this.email);

  final String email;
}

/// Почта не приняла письмо — S1.5-err.
final class ResetMailFailedCommand extends PasswordResetCommand {
  const ResetMailFailedCommand();
}

/// Тост: нет сети или сервер не ответил (⏳ дизайнер №34).
final class ResetNoticeCommand extends PasswordResetCommand {
  const ResetNoticeCommand(this.notice);

  final AuthNotice notice;
}
