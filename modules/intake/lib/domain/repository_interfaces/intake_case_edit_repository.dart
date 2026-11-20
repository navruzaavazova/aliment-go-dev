import 'package:intake/domain/entities/intake_draft.dart';

/// Анкета готового дела (D84): дело с сервера черновиком и один патч
/// в конце маршрута.
///
/// Ошибки — как у `CaseRepository`: `CaseNotFoundFailure` (`404`),
/// `CaseArchivedFailure` (`409 case_archived` у патча),
/// `FieldValidationFailure` (`422`), сеть и `5xx` — `AppFailure` сети.
abstract interface class IntakeCaseEditRepository {
  /// `GET /cases/{case_id}` → черновик со всеми шагами анкеты из фактов.
  /// Указатель и пройденные шаги — по умолчанию: их ставит вызывающий.
  Future<IntakeDraft> load(String caseId);

  /// `PATCH /cases/{case_id}/facts` — разница [draft] с делом [baseline]
  /// (`FactsPatchMapper.caseEdit`): только изменённое в шагах маршрута, без
  /// детей, S4.6 и подач; смена статуса стирает только поля окончания.
  Future<void> submit({
    required String caseId,
    required IntakeDraft baseline,
    required IntakeDraft draft,
  });
}
