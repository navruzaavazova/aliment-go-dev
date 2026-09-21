import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';

/// Черновик анкеты в локальном хранилище вместе с состоянием его отправки.
///
/// Черновик пишет экран (через `SaveIntakeStepUseCase`), состояние отправки —
/// только сервис отправки (D45). Все записи идут по одной: ответ сервера,
/// сохранение шага и стирание не перетирают друг друга.
abstract interface class IntakeDraftRepository {
  /// Черновик или `null`, если его нет. Битый JSON, черновик прошлой
  /// установки и сбой чтения — тоже `null`: анкета начинается заново,
  /// а не падает (D45).
  Future<IntakeDraft?> read();

  /// Черновик и состояние его отправки одним чтением — снимок для отправки.
  Future<(IntakeDraft, IntakeSyncState)?> readForSync();

  /// Сохранить черновик шага. Состояние отправки берётся из хранилища,
  /// а не у вызывающего: ревизия растёт, черновик помечается неотправленным.
  /// Пройденные шаги объединяются с уже сохранёнными — сузить их нельзя.
  Future<void> save(IntakeDraft draft);

  /// Сервер принял ревизию [revision] и дело [caseId]. Черновика уже нет —
  /// ничего не пишет (стёртый черновик не воскресает). Черновик менялся после
  /// [revision] — записывает только [caseId], флаг «не отправлено» остаётся.
  Future<void> markSent({required int revision, required String caseId});

  Future<void> clear();
}
