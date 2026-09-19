/// Эндпоинты входа. Контракт — `docs/api/openapi.yaml`, тег `auth`
/// (`x-status: proposed`, ждёт подтверждения бэкенда, D41).
abstract final class AuthUrls {
  static const register = '/api/v1/auth/register';
  static const verifyEmail = '/api/v1/auth/email/verify';
  static const resendCode = '/api/v1/auth/email/resend';
  static const login = '/api/v1/auth/login';
  static const passwordReset = '/api/v1/auth/password/reset';
}
