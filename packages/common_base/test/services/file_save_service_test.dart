import 'dart:io';

import 'package:common_base/services.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const fileName = 'Документы по алиментам 29.09.2026.zip';
  final bytes = Uint8List.fromList([1, 2, 3]);

  late Directory exportDir;

  setUp(() => exportDir = Directory.systemTemp.createTempSync('save_test'));
  tearDown(() => exportDir.deleteSync(recursive: true));

  FilePickerSaveService service(
    Future<Uri?> Function() result, {
    bool removesExportCopy = true,
  }) => FilePickerSaveService(
    saveFile:
        ({
          required String fileName,
          required Uint8List bytes,
          required String mimeType,
        }) async {
          // Как iOS-реализация пакета: копия для экспорта в `tmp/`.
          File('${exportDir.path}/$fileName').writeAsBytesSync(bytes);

          return result();
        },
    removesExportCopy: removesExportCopy,
    exportDirectory: () => exportDir,
  );

  File exportCopy() => File('${exportDir.path}/$fileName');

  Future<FileSaveResult> save(FilePickerSaveService s) =>
      s.save(bytes: bytes, fileName: fileName, mimeType: 'application/zip');

  test('выбрана папка — saved, копия для экспорта удалена', () async {
    final result = await save(service(() async => Uri.file('/Files/a.zip')));

    expect(result, FileSaveResult.saved);
    expect(exportCopy().existsSync(), isFalse);
  });

  test('диалог закрыт — cancelled, копия удалена', () async {
    final result = await save(service(() async => null));

    expect(result, FileSaveResult.cancelled);
    expect(exportCopy().existsSync(), isFalse);
  });

  test('ошибка платформы — FileSaveFailure, копия удалена', () async {
    await expectLater(
      save(service(() async => throw PlatformException(code: 'save_error'))),
      throwsA(isA<FileSaveFailure>()),
    );
    expect(exportCopy().existsSync(), isFalse);
  });

  test('не iOS — чужие файлы в tmp не трогаем', () async {
    await save(service(() async => null, removesExportCopy: false));

    expect(exportCopy().existsSync(), isTrue);
  });

  group('имя от бэкенда санируется', () {
    /// Сохранение с [name]: какое имя ушло в `file_picker`, и копия
    /// для экспорта — под этим именем, как делает iOS-реализация пакета.
    Future<String> saveAs(String name) async {
      late String sentName;
      final service = FilePickerSaveService(
        saveFile:
            ({
              required String fileName,
              required Uint8List bytes,
              required String mimeType,
            }) async {
              sentName = fileName;
              File('${exportDir.path}/$fileName').writeAsBytesSync(bytes);

              return Uri.file('/Files/$fileName');
            },
        removesExportCopy: true,
        exportDirectory: () => exportDir,
      );

      await service.save(
        bytes: bytes,
        fileName: name,
        mimeType: 'application/zip',
      );

      return sentName;
    }

    test('слэш — имя без пути, копия внутри каталога удалена', () async {
      final sent = await saveAs('Жалоба/ОСП.docx');

      expect(sent, 'Жалоба ОСП.docx');
      expect(exportDir.listSync(), isEmpty);
    });

    test('«../» — файл вне каталога экспорта не тронут', () async {
      // Туда указывало бы сырое имя: `<exportDir>/../victim.docx`.
      final outside = Directory.systemTemp.createTempSync('outside');
      addTearDown(() => outside.deleteSync(recursive: true));
      final victim = File('${outside.path}/victim.docx')
        ..writeAsBytesSync(bytes);
      final relative =
          '../${outside.uri.pathSegments.lastWhere((s) => s.isNotEmpty)}/victim.docx';

      final sent = await saveAs(relative);

      expect(sent, isNot(contains('/')));
      expect(sent, isNot(startsWith('.')));
      expect(victim.existsSync(), isTrue);
      expect(exportDir.listSync(), isEmpty);
    });
  });
}
