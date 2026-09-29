import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:common_base/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Uint8List bytesOf(String text) => Uint8List.fromList(utf8.encode(text));

  test('архив распаковывается обратно: имена, порядок, содержимое', () {
    final entries = [
      ZipEntry(name: '01 Жалоба начальнику ОСП.docx', bytes: bytesOf('one')),
      ZipEntry(name: '02 Заявление о розыске.docx', bytes: bytesOf('two')),
    ];

    final zip = const ZipService().encode(entries);
    final archive = ZipDecoder().decodeBytes(zip);

    expect(archive.files.map((f) => f.name), [
      '01 Жалоба начальнику ОСП.docx',
      '02 Заявление о розыске.docx',
    ]);
    expect(utf8.decode(archive.files.first.content), 'one');
    expect(utf8.decode(archive.files.last.content), 'two');
  });

  test('имена в UTF-8 — флаг общего назначения выставлен', () {
    final zip = const ZipService().encode([
      ZipEntry(name: '01 Жалоба.docx', bytes: bytesOf('x')),
    ]);

    // Локальный заголовок: сигнатура (4) + версия (2), затем флаги (2).
    final flags = ByteData.sublistView(zip).getUint16(6, Endian.little);
    expect(flags & 0x800, 0x800);
  });

  test('пустой список — пустой, но валидный архив', () {
    final zip = const ZipService().encode(const []);

    expect(ZipDecoder().decodeBytes(zip).files, isEmpty);
  });
}
