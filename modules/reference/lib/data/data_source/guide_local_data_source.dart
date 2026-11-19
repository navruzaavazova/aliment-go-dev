import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:reference/domain/entities/guide_file.dart';

/// Справочные файлы на устройстве — `<support>/guides/{guide_id}.pdf`
/// (AG-0047, D83). Каталог поддержки приложения, а не документы
/// пользователя: файл служебный, ПДн в нём нет, ОС его не показывает.
///
/// Ошибки файловой системы — [GuideStorageFailure].
abstract interface class GuideLocalDataSource {
  /// Файл [guideId]; `null` — его нет.
  Future<GuideFile?> read(String guideId);

  /// Записать [bytes] под именем [guideId] поверх прежнего.
  Future<GuideFile> write(String guideId, Uint8List bytes);
}

class GuideLocalDataSourceImpl implements GuideLocalDataSource {
  GuideLocalDataSourceImpl({Future<Directory> Function()? supportDirectory})
    : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _supportDirectory;

  static const _folder = 'guides';
  static const _extension = 'pdf';
  static const _partSuffix = '.part';

  /// Id из перечня контракта (латиница и `_`) — в имени файла не выйдет
  /// за пределы папки; другие символы отбрасываются.
  static final RegExp _unsafe = RegExp('[^a-z0-9_]');

  @override
  Future<GuideFile?> read(String guideId) async {
    try {
      final file = await _fileOf(guideId);
      if (!file.existsSync()) return null;

      final size = await file.length();

      // Пустой файл — не «Скачано»: скачаем заново.
      return size == 0 ? null : GuideFile(path: file.path, sizeBytes: size);
    } on FileSystemException catch (e) {
      throw GuideStorageFailure(message: 'Guide not read: ${e.osError}');
    }
  }

  @override
  Future<GuideFile> write(String guideId, Uint8List bytes) async {
    try {
      final file = await _fileOf(guideId);
      await file.parent.create(recursive: true);
      final part = File('${file.path}$_partSuffix');
      await part.writeAsBytes(bytes, flush: true);
      final saved = await part.rename(file.path);

      return GuideFile(path: saved.path, sizeBytes: bytes.length);
    } on FileSystemException catch (e) {
      throw GuideStorageFailure(message: 'Guide not written: ${e.osError}');
    }
  }

  Future<File> _fileOf(String guideId) async {
    final directory = await _supportDirectory();
    final name = guideId.toLowerCase().replaceAll(_unsafe, '');

    return File('${directory.path}/$_folder/$name.$_extension');
  }
}
