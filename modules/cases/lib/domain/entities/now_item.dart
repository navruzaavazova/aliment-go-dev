import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:equatable/equatable.dart';

/// Дело с поводом действовать (уровни 1–6) — карточка «Сейчас» и строка
/// шита «Ещё N дел».
class NowItem extends Equatable {
  const NowItem({
    required this.summary,
    required this.kind,
    required this.state,
  });

  final CaseSummary summary;

  /// Уровень 1–6 — главное состояние [state].
  final CaseStateKind kind;

  /// Главное состояние — из `CaseStateResolver`.
  final CaseState state;

  String get caseId => summary.id;
  String get caseTitle => summary.displayTitle;
  NextAction? get action => summary.nextAction;

  @override
  List<Object?> get props => [summary, kind, state];
}

/// Что показать над списком: [all] — дела с поводом в порядке списка,
/// первое — карточка «Сейчас».
class NowSelection extends Equatable {
  const NowSelection(this.all);

  static const empty = NowSelection(<NowItem>[]);

  final List<NowItem> all;

  /// Карточка «Сейчас»; `null` — делать нечего, карточки нет.
  NowItem? get top => all.isEmpty ? null : all.first;

  /// «Ещё N дел требуют действия» — без того, что в «Сейчас».
  int get moreCount => all.isEmpty ? 0 : all.length - 1;

  @override
  List<Object?> get props => [all];
}
