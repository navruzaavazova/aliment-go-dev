import 'dart:io';

import 'package:common_base/src/services/share_service.dart';
import 'package:common_base/src/utils/file_names.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// «Поделиться» файлом из памяти (S9, D61): share sheet принимает только
/// путь, поэтому байты пишутся во временный файл. В файле могут быть
/// реквизиты взыскателя — он живёт не дольше экрана: [delete] при уходе,
/// [purge] при открытии (файл мог остаться, если приложение убили).
abstract interface class ShareFileService {
  /// Пишет [bytes] во временный файл [fileName] и открывает системный
  /// share sheet. Прошлый файл этого сервиса удаляется. [fileName] приходит
  /// извне (`FileLink.file_name`) и санируется `FileNames.sanitize`.
  /// [origin] — якорь поповера, без него share sheet на iPad падает.
  /// Закрытый без выбора sheet — не ошибка; сбой записи или платформы —
  /// [ShareFailure].
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    Rect? origin,
  });

  /// Удалить файл последнего [share]. Не удалилось — не ошибка.
  Future<void> delete();

  /// Очистить папку временных файлов «Поделиться» целиком.
  Future<void> purge();
}

/// Файл для «Поделиться» не записался или share sheet не открылся.
class ShareFailure extends AppFailure {
  const ShareFailure({super.message = 'Share failed'});

  @override
  List<Object?> get props => [message];
}

/// Временные файлы — в `<tmp>/share/`: своя папка, чтобы [purge] не трогал
/// чужое во временном каталоге.
class TempShareFileService implements ShareFileService {
  TempShareFileService({
    required this._shareService,
    Future<Directory> Function()? temporaryDirectory,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory;

  final ShareService _shareService;
  final Future<Directory> Function() _temporaryDirectory;

  static const _folder = 'share';

  File? _lastFile;

  @override
  Future<void> share({
    required Uint8List bytes,
    required String fileName,
    Rect? origin,
  }) async {
    await delete();

    try {
      final directory = await _shareDirectory();
      await directory.create(recursive: true);
      // Имя без `/` и `..` — файл не выйдет за пределы папки.
      final file = File('${directory.path}/${FileNames.sanitize(fileName)}');
      _lastFile = file;
      await file.writeAsBytes(bytes, flush: true);

      await _shareService.shareFiles([file.path], sharePositionOrigin: origin);
    } on FileSystemException catch (e) {
      throw ShareFailure(message: 'Share file not written: ${e.osError}');
    } on PlatformException catch (e) {
      throw ShareFailure(message: 'Share failed: ${e.code}');
    }
  }

  @override
  Future<void> delete() async {
    final file = _lastFile;
    _lastFile = null;
    if (file == null) return;

    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException {
      // Не удалилось — уберёт [purge] при следующем открытии экрана.
    }
  }

  @override
  Future<void> purge() async {
    _lastFile = null;

    try {
      final directory = await _shareDirectory();
      if (directory.existsSync()) await directory.delete(recursive: true);
    } on FileSystemException {
      // Не удалилось — ОС чистит временный каталог сама.
    }
  }

  Future<Directory> _shareDirectory() async =>
      Directory('${(await _temporaryDirectory()).path}/$_folder');
}
