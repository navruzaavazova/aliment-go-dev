import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Отметка подачи из плана (S9 «Отметить», D62): одна подача в дело,
/// ответ — дело уже с ней. План не устаревает.
///
/// Ошибки — как у `CaseRepository.addSubmission`: `CaseNotFoundFailure`,
/// `FieldValidationFailure`, сетевые — как пришли.
class AddSubmissionUseCase extends UseCase<Case, AddSubmissionParams> {
  const AddSubmissionUseCase({required this._caseRepository});

  final CaseRepository _caseRepository;

  @override
  Future<Case> makeRequest(AddSubmissionParams params) => _caseRepository
      .addSubmission(caseId: params.caseId, submission: params.submission);
}

class AddSubmissionParams extends Equatable {
  const AddSubmissionParams({required this.caseId, required this.submission});

  final String caseId;
  final Submission submission;

  @override
  List<Object?> get props => [caseId, submission];
}
