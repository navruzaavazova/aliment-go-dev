/// Ключ хранилища. Ключи объявляют модули (`enum ... implements StorageKey`),
/// `common_base` домен не знает.
abstract interface class StorageKey {
  String get key;
}
