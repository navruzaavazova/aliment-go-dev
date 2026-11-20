import 'package:case_data/case_data.dart';
import 'package:intake/data/mapper/case_facts_draft_mapper.dart';
import 'package:intake/data/mapper/facts_patch_mapper.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_case_edit_repository.dart';

/// Анкета готового дела поверх `CaseRepository` (D84). Ошибки
/// `CaseRepository` проходят как есть.
class IntakeCaseEditRepositoryImpl implements IntakeCaseEditRepository {
  const IntakeCaseEditRepositoryImpl({
    required this._caseRepository,
    this._draftMapper = const CaseFactsDraftMapper(),
    this._patchMapper = const FactsPatchMapper(),
  });

  final CaseRepository _caseRepository;
  final CaseFactsDraftMapper _draftMapper;
  final FactsPatchMapper _patchMapper;

  @override
  Future<IntakeDraft> load(String caseId) async {
    final caseEntity = await _caseRepository.getCase(caseId: caseId);

    return _draftMapper.toDraft(caseEntity.facts, caseEntity.rawFacts);
  }

  @override
  Future<void> submit({
    required String caseId,
    required IntakeDraft baseline,
    required IntakeDraft draft,
  }) async {
    await _caseRepository.patchFacts(
      caseId: caseId,
      patch: _patchMapper.caseEdit(draft, baseline: baseline),
    );
  }
}
