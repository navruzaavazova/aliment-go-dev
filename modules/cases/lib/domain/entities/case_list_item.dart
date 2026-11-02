import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:equatable/equatable.dart';

/// Карточка списка S2: дело с сервера или анкета на устройстве, по которой
/// дела ещё нет ([summary] `null`).
class CaseListItem extends Equatable {
  const CaseListItem({
    required this.summary,
    required this.state,
    this.isTransferred = false,
  });

  /// Анкета без дела: гость или дело ещё не создано. Черновик — с шагом
  /// или «плана нет», если анкета закончена.
  CaseListItem.localDraft(LocalIntakeDraft draft)
    : summary = null,
      state = CaseState.localDraft(
        finished: draft.finished,
        step: draft.progress,
      ),
      isTransferred = false;

  final CaseSummary? summary;
  final CaseState state;

  /// Перенесено из гостевого режима и ещё не открыто — «Последнее
  /// изменённое» (D69).
  final bool isTransferred;

  bool get isLocalDraft => summary == null;

  @override
  List<Object?> get props => [summary, state, isTransferred];
}
