import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:equatable/equatable.dart';

/// Карточка дела в списке S2 — `CaseSummary` контракта, без `facts`.
///
/// ПДн — только `digest.debtorShortName` (D69): сводку не логировать.
class CaseSummary extends Equatable {
  const CaseSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    this.activeTurnId,
    this.nextAction,
    this.digest = CaseDigest.empty,
  });

  final String id;
  final String title;
  final CaseStatus status;
  final PlanStatus planStatus;

  /// Ход в `processing`; `null` — разбора нет.
  final String? activeTurnId;

  /// Старший повод действовать (D68); `null` — делать нечего.
  final NextAction? nextAction;

  /// Сводка для карточки (D69).
  final CaseDigest digest;

  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    id,
    title,
    status,
    planStatus,
    activeTurnId,
    nextAction,
    digest,
    createdAt,
    updatedAt,
  ];
}
