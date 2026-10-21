/// Навигация Alimentgo: граф маршрутов, врапперы экранов, реализации
/// роутеров, гварды и наблюдатели навигации (`docs/code_rules/navigation.md`).
///
/// Наружу торчит ровно то, что нужно composition root'у: DI-модуль и тип
/// состояния роутера для `MaterialApp.router`. `auto_route` целиком не
/// реэкспортируется намеренно — иначе запрет на импорт библиотеки в экранах
/// обходился бы одним импортом этого барела.
library;

export 'package:auto_route/auto_route.dart' show UrlState;

export 'di/navigation_di_module.dart';
export 'services/background_reset_observer.dart';
export 'services/created_case_visit_marker.dart';
