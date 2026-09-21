import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:equatable/equatable.dart';

/// Дело взыскателя: состояние [facts] плюс то, что о деле знает сервер.
///
/// `title` собирает бэкенд (architecture §7.1), клиент его только показывает.
class Case extends Equatable {
  const Case({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    required this.facts,
  });

  final String id;
  final String title;
  final CaseStatus status;
  final PlanStatus planStatus;
  final DateTime createdAt;
  final DateTime updatedAt;
  final Facts facts;

  @override
  List<Object?> get props => [
    id,
    title,
    status,
    planStatus,
    createdAt,
    updatedAt,
    facts,
  ];
}
