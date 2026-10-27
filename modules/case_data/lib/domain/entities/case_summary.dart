import 'package:case_data/domain/entities/case_digest.dart';
import 'package:case_data/domain/entities/case_status.dart';
import 'package:case_data/domain/entities/next_action.dart';
import 'package:case_data/domain/entities/plan_status.dart';
import 'package:equatable/equatable.dart';

/// Карточка дела в списке S2 — `CaseSummary` контракта, без `facts`.
///
/// ПДн — `digest.debtorShortName` (D69) и [customTitle] (AG-0031): сводку
/// не логировать.
class CaseSummary extends Equatable {
  const CaseSummary({
    required this.id,
    required this.title,
    required this.status,
    required this.planStatus,
    required this.createdAt,
    required this.updatedAt,
    this.customTitle,
    this.archivedAt,
    this.activeTurnId,
    this.nextAction,
    this.digest = CaseDigest.empty,
  });

  final String id;

  /// Название из плана — собирает бэкенд, меняется с версией плана.
  final String title;

  /// Своё название (AG-0031); `null` — не переименовывали.
  final String? customTitle;

  final CaseStatus status;

  /// Когда дело завершили; `null` — не завершено (AG-0031).
  final DateTime? archivedAt;

  final PlanStatus planStatus;

  /// Ход в `processing`; `null` — разбора нет.
  final String? activeTurnId;

  /// Старший повод действовать (D68); `null` — делать нечего.
  final NextAction? nextAction;

  /// Сводка для карточки (D69).
  final CaseDigest digest;

  final DateTime createdAt;
  final DateTime updatedAt;

  /// Название на экране: своё, если есть, иначе из плана (AG-0031).
  String get displayTitle => customTitle ?? title;

  bool get isArchived => status.isArchived;

  @override
  List<Object?> get props => [
    id,
    title,
    customTitle,
    status,
    archivedAt,
    planStatus,
    activeTurnId,
    nextAction,
    digest,
    createdAt,
    updatedAt,
  ];
}
