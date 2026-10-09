import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Правка подачи дела из «Мои подачи» (S4.5b-edit, D63): подача целиком,
/// ответ — дело с новыми треками.
///
/// Ошибки — как у `CaseRepository.updateSubmission`: `SubmissionGoneFailure`,
/// `FieldValidationFailure`, сетевые — как пришли.
class UpdateSubmissionUseCase extends UseCase<Case, UpdateSubmissionParams> {
  const UpdateSubmissionUseCase({required this._caseRepository});

  final CaseRepository _caseRepository;

  @override
  Future<Case> makeRequest(UpdateSubmissionParams params) =>
      _caseRepository.updateSubmission(
        caseId: params.caseId,
        submissionId: params.submissionId,
        submission: params.submission,
      );
}

class UpdateSubmissionParams extends Equatable {
  const UpdateSubmissionParams({
    required this.caseId,
    required this.submissionId,
    required this.submission,
  });

  final String caseId;
  final String submissionId;
  final Submission submission;

  @override
  List<Object?> get props => [caseId, submissionId, submission];
}
