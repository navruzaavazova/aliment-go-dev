import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля auth.
enum AuthStorageKey implements StorageKey {
  /// Согласие S0 — `LocalStorage`: версия текста.
  consentVersion('auth_consent_version'),

  /// Согласие S0 — `LocalStorage`: когда принято, ISO 8601 в UTC.
  consentAcceptedAt('auth_consent_accepted_at'),

  /// Черновик регистрации — `SecureStorage`: почта — это ПДн.
  registrationEmail('auth_registration_email');

  const AuthStorageKey(this.key);

  @override
  final String key;
}
