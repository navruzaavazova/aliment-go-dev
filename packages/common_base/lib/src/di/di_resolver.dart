/// Получение зависимостей из модуля. Единственное легальное место вызова —
/// `_screen.dart` экрана; сервис-локатора «из любого места» на проекте нет.
abstract interface class DiResolver {
  bool isRegistered<T extends Object>({String? instanceName});

  T get<T extends Object>({
    String? instanceName,
    Object? param1,
    Object? param2,
  });
}
