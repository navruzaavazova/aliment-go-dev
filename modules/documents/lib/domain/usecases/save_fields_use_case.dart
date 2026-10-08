import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Обычные поля S9 — в факты дела, чтобы не спрашивать их в другом
/// документе (D61). Реквизиты (`transient`) сюда не попадают никогда.
/// `422` — `FieldValidationFailure` с текстами у полей.
class SaveFieldsUseCase extends UseCase<void, SaveFieldsParams> {
  const SaveFieldsUseCase({required this._caseRepository});

  final CaseRepository _caseRepository;

  @override
  Future<void> makeRequest(SaveFieldsParams params) =>
      _caseRepository.patchFacts(
        caseId: params.caseId,
        patch: FactsPatch.fromPaths(params.values),
      );
}

class SaveFieldsParams extends Equatable {
  const SaveFieldsParams({required this.caseId, required this.values});

  final String caseId;

  /// Значения по точечным путям `facts`.
  final Map<String, Object> values;

  @override
  List<Object?> get props => [caseId, values];

  /// Значения — ПДн: в лог только пути.
  @override
  String toString() => 'SaveFieldsParams($caseId, ${values.keys.toList()})';
}
