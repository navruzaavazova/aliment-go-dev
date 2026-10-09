/// «Мои подачи» (AG-0023): подачи дела со сроком и ответом пристава,
/// выход в документ-жалобу, правка и удаление подачи формой S4.5b.
///
/// Сроки и состояния — треки бэкенда (`Case.submission_tracks`, D63);
/// форма и каталог S4.5a — в `intake`, связывает их модуль навигации.
library;

export 'di/my_submissions_di_module.dart';
export 'domain/entities/exit_step.dart';
export 'domain/entities/submission_edit_request.dart';
export 'domain/entities/submissions_form_outcome.dart';
export 'domain/entities/submissions_target.dart';
export 'presentation/my_submissions_screen.dart';
export 'router/my_submissions_router.dart';
