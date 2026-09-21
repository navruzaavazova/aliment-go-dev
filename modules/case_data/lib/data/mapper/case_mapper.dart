import 'package:case_data/data/dto/case_response.dart';
import 'package:case_data/domain/entities/case.dart';

/// `CaseResponse` → [Case].
extension CaseMapper on CaseResponse {
  Case toEntity() => Case(
    id: id,
    title: title,
    status: status,
    planStatus: planStatus,
    createdAt: createdAt,
    updatedAt: updatedAt,
    facts: facts,
  );
}
