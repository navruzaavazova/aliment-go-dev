/// Домен дела: состояние дела (`facts`) на сервере и два его эндпоинта.
///
/// Доменный модуль, а не фича (D46): от него зависят анкета, список дел,
/// ситуация и план, а друг от друга фичи зависеть не могут. Образец —
/// `modules/tokens`.
library;

export 'di/case_di_module.dart';
export 'domain/entities/case.dart';
export 'domain/entities/case_status.dart';
export 'domain/entities/facts_patch.dart';
export 'domain/entities/plan_status.dart';
export 'domain/repository_interfaces/case_repository.dart';
