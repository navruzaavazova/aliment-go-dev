import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Сборка документа после дозаполнения (D61): рендер на бэкенде, реквизиты
/// взыскателя — только в `transient_facts` этого запроса.
class RenderDocumentUseCase
    extends UseCase<RenderedDocument, RenderDocumentParams> {
  const RenderDocumentUseCase({required this._documentRepository});

  final DocumentRepository _documentRepository;

  @override
  Future<RenderedDocument> makeRequest(RenderDocumentParams params) =>
      _documentRepository.render(
        caseId: params.caseId,
        templateId: params.templateId,
        transientFacts: FactsPatch.fromPaths(params.transientValues),
      );
}

class RenderDocumentParams extends Equatable {
  const RenderDocumentParams({
    required this.caseId,
    required this.templateId,
    this.transientValues = const {},
  });

  final String caseId;
  final String templateId;

  /// Реквизиты по точечным путям; пусто — запрос без тела.
  final Map<String, Object> transientValues;

  @override
  List<Object?> get props => [caseId, templateId, transientValues];

  /// Реквизиты — ПДн: в лог только пути.
  @override
  String toString() =>
      'RenderDocumentParams($caseId, $templateId, '
      '${transientValues.keys.toList()})';
}
