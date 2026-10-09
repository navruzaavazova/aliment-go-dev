import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Удаление подачи дела из «Мои подачи» (S4.5b-edit, D63); ответ — дело
/// без неё.
///
/// Ошибки — как у `CaseRepository.deleteSubmission`: `SubmissionGoneFailure`,
/// сетевые — как пришли.
class DeleteSubmissionUseCase extends UseCase<Case, DeleteSubmissionParams> {
  const DeleteSubmissionUseCase({required this._caseRepository});

  final CaseRepository _caseRepository;

  @override
  Future<Case> makeRequest(DeleteSubmissionParams params) =>
      _caseRepository.deleteSubmission(
        caseId: params.caseId,
        submissionId: params.submissionId,
      );
}

class DeleteSubmissionParams extends Equatable {
  const DeleteSubmissionParams({
    required this.caseId,
    required this.submissionId,
  });

  final String caseId;
  final String submissionId;

  @override
  List<Object?> get props => [caseId, submissionId];
}
