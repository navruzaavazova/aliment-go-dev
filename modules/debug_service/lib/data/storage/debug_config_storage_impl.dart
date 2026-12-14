import 'package:common_base/storage.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:debug_service/data/storage/debug_storage_key.dart';
import 'package:debug_service/domain/entities/debug_config.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';

/// Конфиг дебага в local storage — по полю на ключ (JSON тут только мешал бы:
/// схема из шести примитивов и читается прямо в prefs при разборе бага).
class DebugConfigStorageImpl implements DebugConfigStorage {
  const DebugConfigStorageImpl(this._storage);

  final LocalStorage _storage;

  @override
  DebugConfig read() => DebugConfig(
    serverKind: _serverKindOf(_storage.getString(DebugStorageKey.serverKind)),
    customBaseUrl: _storage.getString(DebugStorageKey.customBaseUrl) ?? '',
    isProxyEnabled: _storage.getBool(DebugStorageKey.isProxyEnabled) ?? false,
    proxyAddress:
        _storage.getString(DebugStorageKey.proxyAddress) ??
        DebugConfig.defaultProxyAddress,
    useMocks: _storage.getBool(DebugStorageKey.useMocks) ?? true,
    showDemoCases: _storage.getBool(DebugStorageKey.showDemoCases) ?? true,
  );

  @override
  Future<void> save(DebugConfig config) async {
    final serverKind = config.serverKind;

    await (serverKind == null
        ? _storage.remove(DebugStorageKey.serverKind)
        : _storage.setString(DebugStorageKey.serverKind, serverKind.name));
    await _storage.setString(
      DebugStorageKey.customBaseUrl,
      config.customBaseUrl,
    );
    await _storage.setBool(
      DebugStorageKey.isProxyEnabled,
      config.isProxyEnabled,
    );
    await _storage.setString(DebugStorageKey.proxyAddress, config.proxyAddress);
    await _storage.setBool(DebugStorageKey.useMocks, config.useMocks);
    await _storage.setBool(DebugStorageKey.showDemoCases, config.showDemoCases);
  }

  /// Неизвестное значение (откат версии, ручная правка prefs) — как «не выбрано».
  static ServerKind? _serverKindOf(String? raw) =>
      raw == null ? null : tryOrNull(() => ServerKind.values.byName(raw));
}
