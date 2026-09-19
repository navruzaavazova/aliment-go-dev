import 'package:debug_service/domain/services/http_inspector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_alice/alice.dart';
import 'package:network/network.dart';

/// HTTP-инспектор на flutter_alice. Открывается поверх текущего экрана
/// через `navigatorKey` — своего роутера у дебага нет.
class AliceHttpInspector implements HttpInspector {
  AliceHttpInspector(GlobalKey<NavigatorState> navigatorKey)
    : _alice = Alice(
        navigatorKey: navigatorKey,
        // Уведомление о каждом запросе мешает, инспектор открывают из меню.
        showNotification: false,
        darkTheme: true,
      ) {
    // `AliceCore` внутри пакета — синглтон процесса: после рестарта новый
    // `Alice` получает старый core с мёртвым ключом навигатора. Ставим явно,
    // иначе инспектор молча не откроется.
    _alice.setNavigatorKey(navigatorKey);
  }

  final Alice _alice;

  /// Один интерцептор на инстанс: каждый вызов `getDioInterceptor()`
  /// создаёт новый объект, а в `Dio` он должен быть один.
  late final Interceptor _interceptor = _alice.getDioInterceptor();

  @override
  Interceptor? get dioInterceptor => _interceptor;

  @override
  void show() => _alice.showInspector();
}
