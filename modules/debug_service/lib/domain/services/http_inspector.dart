import 'package:network/network.dart';

/// HTTP-инспектор для QA. В prod-сборке — заглушка:
/// [dioInterceptor] равен `null`, [show] ничего не делает.
abstract interface class HttpInspector {
  /// Интерцептор для единственного `Dio` приложения.
  Interceptor? get dioInterceptor;

  /// Открыть инспектор поверх текущего экрана.
  void show();
}
