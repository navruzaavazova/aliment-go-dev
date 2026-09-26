/// Домен дела: состояние дела (`facts`) на сервере и его ходы — эндпоинты
/// `cases` и `turns` в `proposed`.
///
/// Доменный модуль, а не фича (D46): от него зависят анкета, список дел,
/// ситуация и план, а друг от друга фичи зависеть не могут. Образец —
/// `modules/tokens`.
library;

export 'di/case_di_module.dart';
export 'domain/entities/case.dart';
export 'domain/entities/case_ref.dart';
export 'domain/entities/case_status.dart';
export 'domain/entities/facts_patch.dart';
export 'domain/entities/plan_status.dart';
export 'domain/entities/question_answer.dart';
export 'domain/entities/turn.dart';
export 'domain/entities/turn_failure_code.dart';
export 'domain/entities/turn_input.dart';
export 'domain/entities/turn_result.dart';
export 'domain/entities/turn_snapshot.dart';
export 'domain/entities/turn_stage.dart';
export 'domain/entities/turn_status.dart';
export 'domain/failures/case_not_found_failure.dart';
export 'domain/failures/turn_in_progress_failure.dart';
export 'domain/failures/turn_not_cancellable_failure.dart';
export 'domain/failures/turn_not_found_failure.dart';
export 'domain/repository_interfaces/case_repository.dart';
export 'domain/repository_interfaces/turn_repository.dart';
export 'domain/services/pending_case_service.dart';
