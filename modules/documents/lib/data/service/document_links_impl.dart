import 'package:common_base/services.dart';
import 'package:documents/domain/services/document_links.dart';

/// Сайт ГУФССП — внешним браузером через `AppUrlLauncher`. Не открылось
/// (нет браузера) — молча: показать человеку здесь нечего.
class DocumentLinksImpl implements DocumentLinks {
  const DocumentLinksImpl({required this._launcher});

  final AppUrlLauncher _launcher;

  @override
  Future<void> openRegionSite(Uri site) => _launcher.open(site.toString());
}
