import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:equatable/equatable.dart';

/// Сборка .zip в памяти (D56): комплект документов с S8. Имена — UTF-8,
/// порядок записей — как в [encode].
class ZipService {
  const ZipService();

  Uint8List encode(List<ZipEntry> entries) {
    final archive = Archive();
    for (final entry in entries) {
      archive.addFile(ArchiveFile.bytes(entry.name, entry.bytes));
    }

    return ZipEncoder().encodeBytes(archive);
  }
}

/// Файл внутри архива: имя с расширением и содержимое.
class ZipEntry extends Equatable {
  const ZipEntry({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;

  @override
  List<Object?> get props => [name, bytes];
}
