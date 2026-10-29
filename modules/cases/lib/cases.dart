/// Мои дела (AG-0029, D68): список дел S2 — корень приложения — с карточкой
/// «Сейчас» и шитом «Ещё N дел», хаб дела S3.
///
/// Дела, план, отметки «открыто» и черновик анкеты — `case_data`; переходы
/// связывает модуль навигации.
library;

export 'data/service/cases_local_reset.dart';
export 'di/case_hub_di_module.dart';
export 'di/cases_di_module.dart';
export 'domain/entities/complaint_target.dart';
export 'presentation/cases/cases_screen.dart';
export 'presentation/hub/case_hub_screen.dart';
export 'router/case_hub_router.dart';
export 'router/cases_router.dart';
