import 'package:debug_service/domain/services/http_inspector.dart';
import 'package:network/network.dart';

/// Заглушка для сборок без дебага: в `Dio` не добавляется ничего,
/// открывать нечего.
class NoopHttpInspector implements HttpInspector {
  const NoopHttpInspector();

  @override
  Interceptor? get dioInterceptor => null;

  @override
  void show() {}
}
