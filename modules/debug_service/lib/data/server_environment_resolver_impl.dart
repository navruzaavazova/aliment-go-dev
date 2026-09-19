import 'package:common_base/utils.dart';
import 'package:debug_service/domain/entities/server_presets.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:debug_service/domain/services/server_environment_resolver.dart';

/// Сохранённый выбор сервера читается только там, где доступен дебаг:
/// prod-сборка на устройстве QA обязана игнорировать чужие настройки.
class ServerEnvironmentResolverImpl implements ServerEnvironmentResolver {
  const ServerEnvironmentResolverImpl({
    required this._storage,
    required this._presets,
    required this._flavor,
    required this._isDebugAvailable,
  });

  final DebugConfigStorage _storage;
  final ServerPresets _presets;
  final Flavor _flavor;
  final bool _isDebugAvailable;

  @override
  String resolveBaseUrl() => _isDebugAvailable
      ? _storage.read().effectiveBaseUrl(_presets, _flavor)
      : _presets.baseUrlFor(_flavor);
}
