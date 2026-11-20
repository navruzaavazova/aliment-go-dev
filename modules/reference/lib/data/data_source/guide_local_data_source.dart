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

  /// Записать [bytes] под именем [guideId] поверх прежнего. Пустые
  /// [bytes] — [GuideStorageFailure]: пустой PDF — не «Скачано»,
  /// прежний файл не трогаем.
  Future<GuideFile> write(String guideId, Uint8List bytes);
}

class GuideLocalDataSourceImpl implements GuideLocalDataSource {
  GuideLocalDataSourceImpl({Future<Directory> Function()? supportDirectory})
    : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _supportDirectory;

  static const _folder = 'guides';
  static const _extension = 'pdf';
  static const _partSuffix = '.part';

  /// Номер записи в процессе — у каждой свой `.part` (ревью AG-0047).
  static int _writeSeq = 0;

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

  /// Запись через свой `.part` и `rename`: две записи одного файла
  /// (ушли с S8 во время скачивания, вернулись и нажали снова) не делят
  /// `.part`. `rename` не удался, а готовый файл уже лежит (его положила
  /// другая запись) — это он, не сбой.
  @override
  Future<GuideFile> write(String guideId, Uint8List bytes) async {
    if (bytes.isEmpty) {
      throw const GuideStorageFailure(message: 'Guide is empty');
    }

    File? part;
    try {
      final file = await _fileOf(guideId);
      await file.parent.create(recursive: true);
      part = File(
        '${file.path}.$pid.${DateTime.now().microsecondsSinceEpoch}'
        '.${_writeSeq++}$_partSuffix',
      );
      await part.writeAsBytes(bytes, flush: true);
      try {
        final saved = await part.rename(file.path);

        return GuideFile(path: saved.path, sizeBytes: bytes.length);
      } on FileSystemException {
        if (await read(guideId) case final saved?) return saved;
        rethrow;
      }
    } on FileSystemException catch (e) {
      throw GuideStorageFailure(message: 'Guide not written: ${e.osError}');
    } finally {
      if (part != null && part.existsSync()) {
        try {
          await part.delete();
        } on FileSystemException {
          // Остаток `.part` не мешает: имя у следующей записи другое.
        }
      }
    }
  }

  Future<File> _fileOf(String guideId) async {
    final directory = await _supportDirectory();
    final name = guideId.toLowerCase().replaceAll(_unsafe, '');

    return File('${directory.path}/$_folder/$name.$_extension');
  }
}
