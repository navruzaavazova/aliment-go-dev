import 'dart:typed_data';

/// Файлы пользователя в documents-директории приложения.
abstract interface class FileStorage {
  /// Сохраняет [bytes] в новый файл с расширением [extension] (без точки),
  /// возвращает путь к файлу.
  Future<String> saveFile(Uint8List bytes, {required String extension});

  /// Удаляет файл; отсутствие файла — не ошибка.
  Future<void> deleteFile({required String filePath});
}
