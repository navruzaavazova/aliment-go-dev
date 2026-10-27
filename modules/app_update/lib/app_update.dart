/// Обязательное обновление (D70): `426 upgrade_required` на любом запросе —
/// блок поверх всего приложения, S0 и S1 тоже, без «назад».
///
/// Наружу торчат DI-модуль, вердикт и обёртка-блок: её ставит корень
/// приложения в `MaterialApp.router(builder:)`. Ссылки на магазины —
/// конфиг приложения.
library;

export 'data/service/upgrade_requirement_impl.dart' show UpgradeRequirementImpl;
export 'di/app_update_di_module.dart';
export 'domain/entities/store_links.dart';
export 'domain/services/upgrade_requirement.dart';
export 'presentation/upgrade_gate.dart';
