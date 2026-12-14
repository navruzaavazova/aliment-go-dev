import 'package:debug_service/domain/services/debug_config_storage.dart';
import 'package:network/network.dart';

/// Показывать ли 13 демо-дел спецблоков (`blk-*`) в «Мои дела» — заголовком
/// `X-Demo-Cases: on|off` (AG-0059). Его читает только Mockoon в `GET cases`;
/// заголовок важнее переменной `MOCKOON_BLK_CASES` мока, поэтому каждое
/// устройство управляет своим списком, а у остальных на Render всё как было.
///
/// [isEnabled] — dev-сборка с дебагом: в prod и без дебаг-меню заголовка нет,
/// настоящий бэкенд о моке не знает. Выбор читается на каждый запрос, а не
/// при создании: так переключатель не зависит от того, пересоздан ли `Dio`.
class DemoCasesInterceptor extends Interceptor {
  const DemoCasesInterceptor({required this._storage, required this.isEnabled});

  static const String headerName = 'X-Demo-Cases';
  static const String shown = 'on';
  static const String hidden = 'off';

  final DebugConfigStorage _storage;
  final bool isEnabled;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (isEnabled) {
      options.headers[headerName] = _storage.read().showDemoCases
          ? shown
          : hidden;
    }
    handler.next(options);
  }
}
