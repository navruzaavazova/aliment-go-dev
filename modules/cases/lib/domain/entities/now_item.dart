import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/now_kind.dart';
import 'package:equatable/equatable.dart';

/// Повод действовать по одному делу — строка «Сейчас» и шита «Ещё N дел».
///
/// [caseId] и [caseTitle] — `null` у анкеты, по которой дело ещё не создано
/// (гость, нет сети). [action] — серверный повод; у «Закончите анкету»
/// его нет.
class NowItem extends Equatable {
  const NowItem({required this.kind, this.caseId, this.caseTitle, this.action});

  final NowKind kind;
  final String? caseId;
  final String? caseTitle;
  final NextAction? action;

  @override
  List<Object?> get props => [kind, caseId, caseTitle, action];
}

/// Что показать над списком: [all] — дела с поводом по приоритету,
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
