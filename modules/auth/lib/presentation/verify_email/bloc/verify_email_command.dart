part of 'verify_email_bloc.dart';

sealed class VerifyEmailCommand extends UiCommand {
  const VerifyEmailCommand();
}

/// Почта подтверждена, сессия открыта — на S1.4.
final class EmailVerifiedCommand extends VerifyEmailCommand {
  const EmailVerifiedCommand();
}

/// Очистить ячейки: новый код или блокировка. [focus] — вернуть клавиатуру
/// (новый код пришёл, можно вводить).
final class CodeResetCommand extends VerifyEmailCommand {
  const CodeResetCommand({required this.focus});

  final bool focus;
}

/// Письмо с новым кодом не ушло.
final class CodeMailFailedCommand extends VerifyEmailCommand {
  const CodeMailFailedCommand();
}

/// Тост после проверки кода: нет сети или сервер не ответил.
final class VerifyNoticeCommand extends VerifyEmailCommand {
  const VerifyNoticeCommand(this.notice);

  final AuthNotice notice;
}

/// Тост после повтора кода.
final class ResendNoticeCommand extends VerifyEmailCommand {
  const ResendNoticeCommand(this.notice);

  final AuthNotice notice;
}
