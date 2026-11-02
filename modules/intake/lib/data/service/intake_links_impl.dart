import 'package:common_base/services.dart';
import 'package:intake/domain/services/intake_links.dart';

/// Реестры и сайты ФССП — внешним браузером через `AppUrlLauncher`.
/// Не открылось (нет браузера) — молча: показать человеку здесь нечего.
class IntakeLinksImpl implements IntakeLinks {
  const IntakeLinksImpl({required this._launcher});

  /// Адреса — из инструкции клиента
  /// (`docs/client/инструкция как направлять ходатайства и жалобы.docx`).
  static const String wantedRegistryUrl = 'https://fssp.gov.ru/iss/ip_search';
  static const String fsspDatabaseUrl = 'https://fssp.gov.ru/iss/ip';

  /// Поиск отделов — адрес из анализа AG-0034 по материалам клиента.
  static const String ospSearchUrl = 'https://r98.fssp.gov.ru/iss/osp';

  final AppUrlLauncher _launcher;

  @override
  Future<void> openWantedRegistry() => _launcher.open(wantedRegistryUrl);

  @override
  Future<void> openFsspDatabase() => _launcher.open(fsspDatabaseUrl);

  @override
  Future<void> openOspSearch() => _launcher.open(ospSearchUrl);

  @override
  Future<void> openRegionSite(Uri site) => _launcher.open(site.toString());
}
