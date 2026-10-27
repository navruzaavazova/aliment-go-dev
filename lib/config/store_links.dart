import 'package:app_update/app_update.dart';

/// Страницы приложения в магазинах — кнопка блока обязательного обновления
/// (D70). Константы, а не ответ сервера: блок работает, когда сервер
/// на старую версию отвечает только `426`.
// TODO(AG-0031): id приложения в App Store появится с первой публикацией
// (followups); до этого — главная App Store.
const StoreLinks appStoreLinks = StoreLinks(
  appStore: 'https://apps.apple.com/',
  googlePlay:
      'https://play.google.com/store/apps/details?id=com.simpl.alimentgo',
);
