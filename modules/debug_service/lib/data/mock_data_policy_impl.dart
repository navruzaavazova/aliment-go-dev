import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:debug_service/domain/services/debug_config_storage.dart';

/// Моки — только в dev и только пока их не выключили в дебаг-меню.
///
/// Сохранённый выбор, как и адрес сервера, читается только там, где дебаг
/// доступен: prod-сборка обязана ходить на сервер при любых настройках.
class MockDataPolicyImpl implements MockDataPolicy {
  const MockDataPolicyImpl({
    required this._storage,
    required this._flavor,
    required this._isDebugAvailable,
  });

  final DebugConfigStorage _storage;
  final Flavor _flavor;
  final bool _isDebugAvailable;

  @override
  bool get isEnabled {
    if (_flavor != Flavor.dev) return false;

    return !_isDebugAvailable || _storage.read().useMocks;
  }
}
