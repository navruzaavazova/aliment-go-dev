import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case.dart';
import 'package:case_data/domain/entities/facts_patch.dart';

/// Дело на сервере: создание, правка фактов, чтение и отметка подачи.
///
/// Ошибки — `AppFailure` (`ServerFailure` с кодом при любом статусе,
/// кроме 401, — D42); `Result` собирает use case, как и везде в проекте.
/// 401 сюда не доходит: его разбирают `AuthInterceptor` и `SessionExpiredHandler`.
abstract interface class CaseRepository {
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
}
