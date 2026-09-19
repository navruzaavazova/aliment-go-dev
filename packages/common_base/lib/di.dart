/// DI: `BaseDiModule`, `DiScopeWidget`, `DiResolver`.
///
/// Единственное место реэкспорта `get_it` — `GetIt` нужен в сигнатуре
/// `initModule`; отдельная зависимость на get_it модулям не нужна.
library;

export 'package:get_it/get_it.dart';

export 'src/di/base_di_module.dart';
export 'src/di/di_resolver.dart';
export 'src/di/di_scope_widget.dart';
