import 'package:common_base/storage.dart';

/// Ключи local storage модуля debug_service. Незащищённое хранилище:
/// ПД тут нет, только адреса и флаги.
enum DebugStorageKey implements StorageKey {
  serverKind('debug_server_kind'),
  customBaseUrl('debug_custom_base_url'),
  isProxyEnabled('debug_proxy_enabled'),
  proxyAddress('debug_proxy_address'),
  useMocks('debug_use_mocks'),
  showDemoCases('debug_show_demo_cases');

  const DebugStorageKey(this.key);

  @override
  final String key;
}
