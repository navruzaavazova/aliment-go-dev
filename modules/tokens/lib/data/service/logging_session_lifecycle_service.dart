import 'package:core_contracts/core_contracts.dart';
import 'package:tokens/domain/services/session_lifecycle_service.dart';

/// Заглушка до решения ⏳ Q10 (способ входа): только лог, без навигации —
/// экрана входа ещё нет.
class LoggingSessionLifecycleService implements SessionLifecycleService {
  const LoggingSessionLifecycleService(this._logger);

  final Logger _logger;

  @override
  Future<void> onSessionExpired() async {
    _logger.warning('Сессия истекла: refresh-токен мёртв, storage очищен');
  }
}
