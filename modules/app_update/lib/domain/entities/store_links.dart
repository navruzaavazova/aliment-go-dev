/// Страницы приложения в магазинах — кнопка «Обновить в …» блока
/// обновления. Константы приложения, а не ответ сервера: блок должен
/// работать, когда сервер уже ничего, кроме `426`, не отвечает (D70).
class StoreLinks {
  const StoreLinks({required this.appStore, required this.googlePlay});

  final String appStore;
  final String googlePlay;
}
