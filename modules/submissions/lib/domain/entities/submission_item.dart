import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/exit_step.dart';

/// Подача в списке «Мои подачи»: сама подача, её трек с бэкенда,
/// документы каталога и шаг плана с документом-выходом.
class SubmissionItem extends Equatable {
  const SubmissionItem({
    required this.submission,
    this.track,
    this.document,
    this.exitDocument,
    this.exitStep,
  });

  final Submission submission;

  /// Трек подачи; `null` — у подачи нет `id` или трека: `unknown`.
  final SubmissionTrack? track;

  /// Документ подачи в каталоге; `null` — нет в текущей версии.
  final CatalogItem? document;

  /// Документ-выход в каталоге; `null` — выхода нет или его нет в каталоге.
  final CatalogItem? exitDocument;

  /// Шаг плана с выходом — только при `exit_in_plan` и найденном шаге;
  /// иначе выход открывается «из каталога».
  final ExitStep? exitStep;

  SubmissionTrackState get state =>
      track?.state ?? SubmissionTrackState.unknown;

  /// Правка и удаление — только у подачи с `id` (D63).
  bool get canEdit => submission.id != null;

  @override
  List<Object?> get props => [
    submission,
    track,
    document,
    exitDocument,
    exitStep,
  ];
}
