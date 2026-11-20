import 'package:equatable/equatable.dart';
import 'package:intake/domain/entities/intake_draft.dart';

/// Анкета готового дела на входе (D84): [baseline] — дело как пришло
/// с сервера, [draft] — черновик правки из него (новый статус, шаг 1,
/// пройденных шагов нет).
///
/// [baseline] нужен патчу правки: на сервер уходит только то, что правка
/// поменяла относительно дела (`FactsPatchMapper.caseEdit`), — нетронутое
/// и не попавшее в черновик без потерь (рубли с копейками) не перезаписывается.
class CaseEditDraft extends Equatable {
  const CaseEditDraft({required this.baseline, required this.draft});

  final IntakeDraft baseline;
  final IntakeDraft draft;

  @override
  List<Object?> get props => [baseline, draft];
}
