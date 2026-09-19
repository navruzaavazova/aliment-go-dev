import 'dart:io';
import 'dart:typed_data';

import 'package:common_base/src/storage/file_storage/file_storage.dart';
import 'package:path_provider/path_provider.dart';

class FileStorageImpl implements FileStorage {
  const FileStorageImpl();

  @override
  Future<String> saveFile(Uint8List bytes, {required String extension}) async {
    final directory = await getApplicationDocumentsDirectory();
    final normalizedExtension = extension.startsWith('.')
        ? extension.substring(1)
        : extension;
    final name =
        '${DateTime.now().millisecondsSinceEpoch}.$normalizedExtension';
    final file = File('${directory.path}${Platform.pathSeparator}$name');

    await file.writeAsBytes(bytes, flush: true);

    return file.path;
  }

  @override
  Future<void> deleteFile({required String filePath}) async {
    final file = File(filePath);
    if (await file.exists()) await file.delete();
  }
}
