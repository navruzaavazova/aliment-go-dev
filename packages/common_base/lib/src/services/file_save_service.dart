import 'dart:io';

import 'package:common_base/src/utils/file_names.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

/// Чем закончился системный «Сохранить».
enum FileSaveResult {
  /// Файл записан туда, куда выбрал пользователь.
  saved,

  /// Пользователь закрыл диалог — не ошибка (D56).
  cancelled,
}

/// Системный «Сохранить»: папку выбирает пользователь (D56). Байты — из
/// памяти; на диск приложение само ничего не пишет.
abstract interface class FileSaveService {
  /// [fileName] приходит извне (`FileLink.file_name` от бэкенда) и перед
  /// сохранением санируется `FileNames.sanitize`: без пути, `..`
  /// и управляющих символов. Ошибка платформы — [FileSaveFailure].
  Future<FileSaveResult> save({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  });
}

/// Диалог «Сохранить» не открылся или не записал файл.
class FileSaveFailure extends AppFailure {
  const FileSaveFailure({super.message = 'File save failed'});

  @override
  List<Object?> get props => [message];
}

/// Сохранение через `file_picker`: Android — SAF «Создать документ»,
/// iOS — document picker «Сохранить в Файлы».
///
/// На iOS пакет пишет копию файла в `tmp/` приложения для экспорта и не
/// удаляет её — в копии ПДн. Удаляем её сами после диалога при любом исходе.
class FilePickerSaveService implements FileSaveService {
  FilePickerSaveService({
    Future<Uri?> Function({
      required String fileName,
      required Uint8List bytes,
      required String mimeType,
    })?
    saveFile,
    bool? removesExportCopy,
    Directory Function()? exportDirectory,
  }) : _saveFile = saveFile ?? _filePickerSave,
       _removesExportCopy = removesExportCopy ?? Platform.isIOS,
       _exportDirectory = exportDirectory ?? (() => Directory.systemTemp);

  final Future<Uri?> Function({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  })
  _saveFile;
  final bool _removesExportCopy;
  final Directory Function() _exportDirectory;

  @override
  Future<FileSaveResult> save({
    required Uint8List bytes,
    required String fileName,
    required String mimeType,
  }) async {
    // Имя уходит в нативный путь `tmp/<name>` на iOS и в наше удаление копии:
    // `/` и `..` вывели бы его за пределы каталога.
    final safeName = FileNames.sanitize(fileName);

    try {
      final uri = await _saveFile(
        fileName: safeName,
        bytes: bytes,
        mimeType: mimeType,
      );

      return uri == null ? FileSaveResult.cancelled : FileSaveResult.saved;
    } on PlatformException catch (e) {
      throw FileSaveFailure(message: 'File save failed: ${e.code}');
    } finally {
      await _removeExportCopy(safeName);
    }
  }

  Future<void> _removeExportCopy(String fileName) async {
    if (!_removesExportCopy) return;

    final directory = _exportDirectory().path;
    final copy = File('$directory/$fileName');
    // Имя уже без разделителей; проверка — последний рубеж: вне каталога
    // экспорта не удаляем ничего.
    if (copy.parent.path != directory) return;

    try {
      if (copy.existsSync()) await copy.delete();
    } on FileSystemException {
      // Не удалилось — iOS чистит `tmp/` сам; сохранение от этого не падает.
    }
  }

  static Future<Uri?> _filePickerSave({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) => FilePicker.saveFile(
    fileName: fileName,
    bytes: bytes,
    mimeType: mimeType,
  );
}
