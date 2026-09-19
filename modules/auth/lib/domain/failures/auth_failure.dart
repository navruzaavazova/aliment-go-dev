import 'package:core_contracts/core_contracts.dart';

/// Ошибки входа по `code` из `detail` ответа (`docs/api/openapi.yaml`,
/// тег `auth`).
///
/// Только они — часть сценария экранов: сеть, 5xx без кода и прочее остаются
/// общими `AppFailure` и уходят в тост. Числа (попытки, паузы, окно повтора)
/// приходят с сервера — тексты экран собирает из них.
sealed class AuthFailure extends AppFailure {
  const AuthFailure({required super.message});
}

/// `400 invalid_credentials` — неверная пара почта/пароль. Какое поле
/// неверно, сервер не раскрывает.
final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure({super.message = 'Invalid credentials'});
}

/// `403 email_not_verified` — пароль верен, почта не подтверждена. Сервер
/// уже отправил код; [resendAfter] — окно до следующего.
final class EmailNotVerifiedFailure extends AuthFailure {
  const EmailNotVerifiedFailure({
    required this.resendAfter,
    super.message = 'Email not verified',
  });

  final Duration resendAfter;

  @override
  List<Object?> get props => <Object?>[message, resendAfter];
}

/// `409 email_taken` — на почту уже есть подтверждённый аккаунт.
final class EmailTakenFailure extends AuthFailure {
  const EmailTakenFailure({super.message = 'Email taken'});
}

/// `400 code_invalid` — код неверен. [attemptsLeft] ≥ 1: на последней
/// неверной попытке сервер отвечает сразу [CodeLockedFailure].
final class CodeInvalidFailure extends AuthFailure {
  const CodeInvalidFailure({
    required this.attemptsLeft,
    super.message = 'Code invalid',
  });

  final int attemptsLeft;

  @override
  List<Object?> get props => <Object?>[message, attemptsLeft];
}

/// `400 code_expired` — срок кода истёк или активного кода нет.
final class CodeExpiredFailure extends AuthFailure {
  const CodeExpiredFailure({super.message = 'Code expired'});
}

/// `429 code_locked` — неверные коды исчерпаны: ввод и новый код —
/// через [retryAfter].
final class CodeLockedFailure extends AuthFailure {
  const CodeLockedFailure({
    required this.retryAfter,
    super.message = 'Code locked',
  });

  final Duration retryAfter;

  @override
  List<Object?> get props => <Object?>[message, retryAfter];
}

/// `429 rate_limited` — письмо просили слишком часто. Следующее —
/// через [retryAfter].
final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure({
    required this.retryAfter,
    super.message = 'Rate limited',
  });

  final Duration retryAfter;

  @override
  List<Object?> get props => <Object?>[message, retryAfter];
}

/// `503 mail_unavailable` — сервис почты не принял письмо; аккаунт и коды
/// не тронуты.
final class MailUnavailableFailure extends AuthFailure {
  const MailUnavailableFailure({super.message = 'Mail unavailable'});
}
