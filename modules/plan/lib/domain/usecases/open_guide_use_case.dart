import 'package:common_base/services.dart';
import 'package:common_base/utils.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:reference/reference.dart';

/// «Открыть» скачанный PDF системным просмотром (AG-0047, SPEC §4). Итог —
/// [FileOpenResult]: файла уже нет — строка снова «Скачать».
class OpenGuideUseCase extends UseCase<FileOpenResult, GuideFile> {
  const OpenGuideUseCase({required this._fileOpenService});

  final FileOpenService _fileOpenService;

  @override
  Future<FileOpenResult> makeRequest(GuideFile params) =>
      _fileOpenService.open(params.path, mimeType: MimeTypes.pdf);
}
