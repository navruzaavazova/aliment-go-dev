/// План S8 (AG-0015): итог хода — план с документами, план без документов
/// (идёт срок ответа) и `stop` «нужен юрист». Состояние выбирается по данным
/// хода; ход и дело — `case_data`, названия документов — каталог `reference`,
/// даты сроков — `DeadlineResolver` ядра (D54).
library;

export 'di/plan_di_module.dart';
export 'domain/entities/plan_target.dart';
export 'presentation/plan_screen.dart';
export 'router/plan_router.dart';
