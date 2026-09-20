/// Навигация Alimentgo: граф маршрутов, врапперы экранов, реализации
/// роутеров, гварды и заглушки ещё не написанных экранов
/// (`docs/code_rules/navigation.md`).
///
/// Наружу торчит ровно то, что нужно composition root'у: DI-модуль и тип
/// состояния роутера для `MaterialApp.router`. `auto_route` целиком не
/// реэкспортируется намеренно — иначе запрет на импорт библиотеки в экранах
/// обходился бы одним импортом этого барела.
library;

export 'package:auto_route/auto_route.dart' show UrlState;

export 'di/navigation_di_module.dart';
