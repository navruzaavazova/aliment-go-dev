import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля situation.
enum SituationStorageKey implements StorageKey {
  /// Черновики S5 всех дел — `SecureStorage`, одной JSON-строкой: текст
  /// ситуации — ПДн (`TurnRequest.message`, `x-pii`).
  drafts('situation_drafts'),

  /// Метка установки — `LocalStorage`. Копия лежит рядом с черновиками:
  /// не совпала — черновики от прошлой установки (keychain на iOS переживает
  /// удаление приложения), стираются. Образец — черновик анкеты (D45).
  draftsInstall('situation_drafts_install');

  const SituationStorageKey(this.key);

  @override
  final String key;
}
