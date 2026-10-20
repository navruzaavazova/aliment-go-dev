import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_pill_kind.dart';
import 'package:equatable/equatable.dart';

/// Карточка списка S2: дело с сервера или анкета на устройстве, по которой
/// дела ещё нет ([summary] `null`).
class CaseListItem extends Equatable {
  const CaseListItem({this.summary, this.pill});

  /// Анкета без дела: гость или дело ещё не создано. Пилюля — «Черновик».
  const CaseListItem.localDraft() : summary = null, pill = CasePillKind.draft;

  final CaseSummary? summary;

  /// `null` — без пилюли.
  final CasePillKind? pill;

  bool get isLocalDraft => summary == null;

  @override
  List<Object?> get props => [summary, pill];
}
