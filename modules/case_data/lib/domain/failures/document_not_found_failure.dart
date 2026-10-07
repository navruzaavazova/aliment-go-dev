import 'package:core_contracts/core_contracts.dart';

/// `404 document_not_found` у `getDocumentFile` — документа нет.
class DocumentNotFoundFailure extends AppFailure {
  const DocumentNotFoundFailure({super.message = 'Document not found'});

  @override
  List<Object?> get props => [message];
}
