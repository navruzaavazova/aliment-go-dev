import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';

/// Итог «Открыть» файла системным просмотром.
enum FileOpenResult {
  /// Открылся в приложении-просмотрщике.
  opened,

  /// Файла по пути нет — его удалила ОС или пользователь.
  notFound,

  /// На устройстве нечем открыть этот тип файла.
  noApp,

  /// Платформа отказала по другой причине.
  failed,
}

/// Открыть файл на устройстве системным просмотром (PDF-инструкция на S8,
/// AG-0047). Интерфейс — чтобы мокать в тестах.
///
/// Файл — в каталоге приложения: разрешений хранилища не нужно, Android
/// отдаёт его просмотрщику через `FileProvider` пакета.
abstract interface class FileOpenService {
  /// Открыть [path]; [mimeType] `null` — по расширению. Не бросает:
  /// итог — [FileOpenResult].
  Future<FileOpenResult> open(String path, {String? mimeType});
}

/// На `open_filex` (Android — `ACTION_VIEW` через свой `FileProvider`, iOS —
/// `UIDocumentInteractionController`).
class OpenFilexFileOpenService implements FileOpenService {
  const OpenFilexFileOpenService({
    Future<OpenResult> Function(String path, {String? type})? open,
  }) : _open = open ?? _openFilex;

  final Future<OpenResult> Function(String path, {String? type}) _open;

  static Future<OpenResult> _openFilex(String path, {String? type}) =>
      OpenFilex.open(path, type: type);

  @override
  Future<FileOpenResult> open(String path, {String? mimeType}) async {
    try {
      final result = await _open(path, type: mimeType);

      return switch (result.type) {
        ResultType.done => FileOpenResult.opened,
        ResultType.fileNotFound => FileOpenResult.notFound,
        ResultType.noAppToOpen => FileOpenResult.noApp,
        ResultType.permissionDenied ||
        ResultType.error => FileOpenResult.failed,
      };
    } on PlatformException {
      return FileOpenResult.failed;
    } on MissingPluginException {
      return FileOpenResult.failed;
    }
  }
}
