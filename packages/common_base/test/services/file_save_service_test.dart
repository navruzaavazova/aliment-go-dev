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
}
