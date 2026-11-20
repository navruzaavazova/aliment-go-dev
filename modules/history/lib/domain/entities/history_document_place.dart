import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Куда S10 открывает документ строки «Подготовлен документ «…»» (AG-0046,
/// D80): S9 «в плане» — со шагом или без, иначе S9 «из каталога».
///
/// Свой тип, а не `DocumentTarget`: `history` от `documents` не зависит
/// (D46), маршрут собирает модуль навигации.
sealed class HistoryDocumentPlace extends Equatable {
  const HistoryDocumentPlace({this.turnId});

  /// Ход текущего плана — S9-submitted открывает с ним «Мои подачи»;
  /// `null` — плана нет.
  final String? turnId;

  @override
  List<Object?> get props => [turnId];
}

/// Документ в шаге текущего плана — подзаголовок «Шаг N · {название}»,
/// срок шага и день плана для «Отметить» (AG-0022).
final class HistoryDocumentInStep extends HistoryDocumentPlace {
  const HistoryDocumentInStep({
    required this.number,
    required this.title,
    required this.planCreatedAt,
    required String super.turnId,
    this.deadline,
  });

  final int number;
  final String title;
  final Deadline? deadline;
  final DateTime planCreatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    number,
    title,
    deadline,
    planCreatedAt,
  ];
}

/// Документ текущего плана без шага.
final class HistoryDocumentInPlan extends HistoryDocumentPlace {
  const HistoryDocumentInPlan({
    required this.planCreatedAt,
    required String super.turnId,
  });

  final DateTime planCreatedAt;

  @override
  List<Object?> get props => [...super.props, planCreatedAt];
}

/// Документа нет в текущем плане, плана нет или он не загрузился —
/// S9 «из каталога» (D63).
final class HistoryDocumentFromCatalog extends HistoryDocumentPlace {
  const HistoryDocumentFromCatalog({super.turnId});
}
