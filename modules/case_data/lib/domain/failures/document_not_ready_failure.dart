import 'package:core_contracts/core_contracts.dart';

/// `409 document_not_ready` у `getDocumentFile` — у документа не хватает
/// обязательных полей, файла нет: факты дела поменялись после рендера.
class DocumentNotReadyFailure extends AppFailure {
  const DocumentNotReadyFailure({super.message = 'Document not ready'});

  @override
  List<Object?> get props => [message];
}
