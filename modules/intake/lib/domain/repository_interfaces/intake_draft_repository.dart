import 'package:case_data/case_data.dart';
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
  ///
  /// [strict] — хранилище не открылось: `IntakeDraftNotReadFailure`, а не
  /// «черновика нет». Битый и чужой черновик и при нём — `null`.
  Future<(IntakeDraft, IntakeSyncState)?> readForSync({bool strict = false});

  /// Сохранить черновик шага. Состояние отправки берётся из хранилища,
  /// а не у вызывающего: ревизия растёт, черновик помечается неотправленным.
  /// Пройденные шаги объединяются с уже сохранёнными — гонка двух записей
  /// не потеряет пройденный шаг. [replaceCompletedSteps] — набор пишется
  /// как есть: только смена статуса производства, где шаги вне нового
  /// маршрута перестают быть пройденными (D73).
  ///
  /// Хранилище не открылось или не приняло запись — `IntakeDraftNotSavedFailure`:
  /// писать поверх непрочитанного нельзя, там может лежать `case_id`.
  Future<void> save(IntakeDraft draft, {bool replaceCompletedSteps = false});

  /// `POST /cases` с ключом [idempotencyKey] сейчас уйдёт — запомнить это
  /// до запроса (`IntakeSyncState.createSent`).
  Future<void> markCreateSent({required String idempotencyKey});

  /// Отправка черновика с ключом [idempotencyKey] упёрлась в отсутствие
  /// сессии, дела ещё нет (`IntakeSyncState.startedAsGuest`, D69).
  Future<void> markStartedAsGuest({required String idempotencyKey});

  /// Сервер принял ревизию [revision] черновика с ключом [idempotencyKey]
  /// в дело [sentCase].
  ///
  /// Ничего не пишет, если черновика уже нет или это другой черновик
  /// (другой ключ — после `clear` ревизии начинаются заново). Флаг
  /// «не отправлено» снимается, только если [applied] и черновик не менялся
  /// после [revision]; иначе записывается только дело.
  Future<void> markSent({
    required String idempotencyKey,
    required int revision,
    required CaseRef sentCase,
    bool applied = true,
  });

  Future<void> clear();
}
