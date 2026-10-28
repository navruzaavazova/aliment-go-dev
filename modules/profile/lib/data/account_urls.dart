/// Эндпоинты аккаунта. Контракт — `docs/api/openapi.yaml`, теги `account`
/// и `auth` (`x-status: proposed`, ждут подтверждения бэкенда, ⏳ Q68).
abstract final class AccountUrls {
  static const me = '/api/v1/me';
  static const deleteMe = '/api/v1/me/delete';
  static const logout = '/api/v1/auth/logout';
}
