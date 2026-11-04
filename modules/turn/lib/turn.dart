/// Цикл одного хода: ожидание разбора S6 — поллинг, скелет плана,
/// «дольше обычного», ошибка хода и отмена (AG-0013) — и уточняющие
/// вопросы S7 с банком вопросов и черновиком ответов (AG-0014), в том числе
/// вопросы спецблока без хода (AG-0037, D74).
library;

export 'data/service/turn_local_reset.dart';
export 'di/questions_di_module.dart';
export 'di/turn_di_module.dart';
export 'domain/entities/questions_target.dart';
export 'domain/entities/turn_target.dart';
export 'presentation/questions/questions_screen.dart';
export 'presentation/turn_screen.dart';
export 'router/questions_router.dart';
export 'router/turn_router.dart';
