import 'package:common_base/storage.dart';

/// Ключи хранилищ модуля обновления.
enum AppUpdateStorageKey implements StorageKey {
  /// Версия контракта, на которой сервер ответил `426`, — `LocalStorage`,
  /// ПДн нет. Другая версия (приложение обновили) — блока нет.
  upgradeRequiredFor('app_update_required_for');

  const AppUpdateStorageKey(this.key);

  @override
  final String key;
}
