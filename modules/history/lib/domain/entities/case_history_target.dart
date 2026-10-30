import 'package:equatable/equatable.dart';

/// Чей журнал открыт: дело и его название для подзаголовка «История · …».
/// Название — с S3: журнал своего запроса за делом не делает.
class CaseHistoryTarget extends Equatable {
  const CaseHistoryTarget({required this.caseId, required this.caseTitle});

  final String caseId;
  final String caseTitle;

  @override
  List<Object?> get props => [caseId, caseTitle];
}
