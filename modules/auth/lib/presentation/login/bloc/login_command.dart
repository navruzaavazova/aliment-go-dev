part of 'login_bloc.dart';

sealed class LoginCommand extends UiCommand {
  const LoginCommand();
}

/// Вход удался — список дел; после истёкшей сессии того же человека —
/// экран, где она кончилась (D70).
final class LoginSucceededCommand extends LoginCommand {
  const LoginSucceededCommand({required this.resumesSession});

  /// Тот же аккаунт и меньше суток после 401: вернуться, где был.
  final bool resumesSession;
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
