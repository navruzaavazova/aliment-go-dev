import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/case_patch.dart';
import 'package:case_data/domain/entities/case_summary.dart';
import 'package:case_data/domain/entities/facts_patch.dart';

/// Дело на сервере: список, создание, правка фактов, чтение и отметка подачи.
///
/// Ошибки — `AppFailure` (`ServerFailure` с кодом при любом статусе,
/// кроме 401, — D42); `Result` собирает use case, как и везде в проекте.
/// 401 сюда не доходит: его разбирают `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class CaseRepository {
  /// `GET /api/v1/cases` — дела пользователя, новые сверху (D68).
  ///
  /// Без `facts`: у каждого дела — статус и старший повод действовать
  /// `next_action`. Пусто — пустой список. Удачный ответ запоминается
  /// на устройстве — [cachedCases] (D70).
  Future<List<CaseSummary>> listCases();

  /// Последний удачный [listCases] с устройства — S2 без сети и при 5xx
  /// (Д-104). Без сети, не бросает: `null` — кэша нет.
  Future<List<CaseSummary>?> cachedCases();

  /// Дело из [cachedCases] — шапка S3 без сети; `null` — его там нет.
  Future<CaseSummary?> cachedSummary(String caseId);

  /// `POST /api/v1/cases` — создать дело сразу с накопленными фактами.
  ///
  /// Анкета зовёт это при первой удачной отправке, а не на входе в первый
  /// шаг: без сети `case_id` взять негде, а заполнять анкету это не мешает (D45).
  /// [idempotencyKey] — заголовок `Idempotency-Key`: повтор с тем же ключом
  /// отдаёт уже созданное дело, а не второе.
  Future<Case> createCase(FactsPatch facts, {required String idempotencyKey});

  /// `PATCH /api/v1/cases/{case_id}/facts` — merge-patch по фактам.
  ///
  /// `422 validation_error` — `FieldValidationFailure` с путями полей
  /// и текстами у них (D61).
  Future<Case> patchFacts({required String caseId, required FactsPatch patch});

  /// `GET /api/v1/cases/{case_id}` — дело целиком.
  ///
  /// В ответе ПДн: дело живёт в памяти экрана, на устройстве не кэшируется
  /// (AG-0015). `404 case_not_found` — `CaseNotFoundFailure`: дело удалено,
  /// повторять нечего.
  Future<Case> getCase({required String caseId});

  /// `PATCH /api/v1/cases/{case_id}` — своё название, завершить, вернуть
  /// в работу (AG-0031). Ответ — дело целиком.
  ///
  /// `404` — `CaseNotFoundFailure`; `409 case_archived` (переименовать
  /// завершённое) — `CaseArchivedFailure`; `409 turn_in_progress`
  /// (завершить при идущем ходе) — `TurnInProgressFailure`.
  Future<Case> updateCase({required String caseId, required CasePatch patch});

  /// `DELETE /api/v1/cases/{case_id}` — удалить дело без восстановления
  /// (AG-0031). Идемпотентно: дела уже нет (`404`) — тоже успех.
  Future<void> deleteCase({required String caseId});

  /// `POST /api/v1/cases/{case_id}/submissions` — отметить подачу (D62).
  ///
  /// Подача дописывается в `facts.submissions`, массив не перезаписывается;
  /// план не устаревает. Ответ — дело с новой подачей.
  /// `404 case_not_found` — `CaseNotFoundFailure`; `422 validation_error` —
  /// `FieldValidationFailure` с путями полей подачи (`delivered_at`…).
  Future<Case> addSubmission({
    required String caseId,
    required Submission submission,
  });

  /// `PUT /api/v1/cases/{case_id}/submissions/{submission_id}` — заменить
  /// подачу целиком (D63). План устаревает, только если ответ сменился на
  /// `formal_reply` или `refusal`. Ответ — дело с треками.
  /// `404` — `SubmissionGoneFailure` (нет подачи или дела, неразличимы);
  /// `422 validation_error` — `FieldValidationFailure`.
  Future<Case> updateSubmission({
    required String caseId,
    required String submissionId,
    required Submission submission,
  });

  /// `DELETE /api/v1/cases/{case_id}/submissions/{submission_id}` — удалить
  /// подачу (D63). Ответ — дело без неё. `404` — `SubmissionGoneFailure`.
  Future<Case> deleteSubmission({
    required String caseId,
    required String submissionId,
  });
}
