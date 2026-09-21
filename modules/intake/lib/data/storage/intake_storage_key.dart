import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля анкеты.
enum IntakeStorageKey implements StorageKey {
  /// Черновик анкеты целиком — `SecureStorage`: ФИО, адреса и дети это ПДн.
  draft('intake_draft'),

  /// Метка установки — `LocalStorage`. Keychain на iOS переживает
  /// переустановку, `SharedPreferences` — нет: черновик без своей метки
  /// остался от прошлой установки и не наш (D45).
  draftInstall('intake_draft_install');

  const IntakeStorageKey(this.key);

  @override
  final String key;
}
