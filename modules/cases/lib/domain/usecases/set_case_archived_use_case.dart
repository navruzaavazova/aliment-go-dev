import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Завершить дело или вернуть в работу (SPEC AG-0031 §4). Ответ — дело
/// целиком: S3 перерисовывается без второго запроса.
class SetCaseArchivedUseCase extends UseCase<Case, SetCaseArchivedParams> {
  const SetCaseArchivedUseCase({required this._repository});

  final CaseRepository _repository;

  @override
  Future<Case> makeRequest(SetCaseArchivedParams params) =>
      _repository.updateCase(
        caseId: params.caseId,
        patch: CaseArchive(isArchived: params.isArchived),
      );
}

class SetCaseArchivedParams extends Equatable {
  const SetCaseArchivedParams({required this.caseId, required this.isArchived});

  final String caseId;
  final bool isArchived;

  @override
  List<Object?> get props => [caseId, isArchived];
}
