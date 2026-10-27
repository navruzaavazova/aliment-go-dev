import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Своё название дела (SPEC AG-0031 §2). Пробелы по краям обрезаются;
/// пусто — `custom_title: null`, название снова из плана.
class RenameCaseUseCase extends UseCase<Case, RenameCaseParams> {
  const RenameCaseUseCase({required this._repository});

  /// Потолок длины — как `CasePatch.custom_title` в контракте.
  static const int maxLength = 60;

  final CaseRepository _repository;

  @override
  Future<Case> makeRequest(RenameCaseParams params) {
    final title = params.title?.trim();

    return _repository.updateCase(
      caseId: params.caseId,
      patch: CaseRename(title == null || title.isEmpty ? null : title),
    );
  }
}

class RenameCaseParams extends Equatable {
  const RenameCaseParams({required this.caseId, required this.title});

  final String caseId;

  /// Как введено; `null` — «Вернуть название из плана».
  final String? title;

  @override
  List<Object?> get props => [caseId, title];
}
