import 'package:alimony_core/alimony_core.dart';
import 'package:common_base/services.dart';
import 'package:intake/domain/services/intake_links.dart';

/// Реестры и сайты ФССП — внешним браузером через `AppUrlLauncher`; адреса —
/// [FsspSites] ядра, общие с планом.
/// Не открылось (нет браузера) — молча: показать человеку здесь нечего.
class IntakeLinksImpl implements IntakeLinks {
  const IntakeLinksImpl({required this._launcher});

  final AppUrlLauncher _launcher;

  @override
  Future<void> openWantedRegistry() => _launcher.open(FsspSites.wantedRegistry);

  @override
  Future<void> openFsspDatabase() => _launcher.open(FsspSites.ipDatabase);

  @override
  Future<void> openOspSearch() => _launcher.open(FsspSites.ospSearch);

  @override
  Future<void> openRegionSite(Uri site) => _launcher.open(site.toString());
}
