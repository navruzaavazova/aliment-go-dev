import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:submissions/domain/entities/submission_item.dart';

/// Всё для экрана «Мои подачи»: дело, подачи по вкладкам в порядке SPEC §2
/// и сводка со счётчиками.
class MySubmissionsData extends Equatable {
  const MySubmissionsData({
    required this.caseEntity,
    required this.active,
    required this.answered,
    required this.all,
  });

  final Case caseEntity;
  final List<SubmissionItem> active;
  final List<SubmissionItem> answered;
  final List<SubmissionItem> all;

  /// Счётчики вкладок и вкладка по умолчанию — из треков дела.
  SubmissionTracksSummary get summary => SubmissionTracksSummary.of(caseEntity);

  bool get isEmpty => all.isEmpty;

  List<SubmissionItem> itemsIn(SubmissionTab tab) => switch (tab) {
    SubmissionTab.active => active,
    SubmissionTab.answered => answered,
    SubmissionTab.all => all,
  };

  /// Подача по id — у всех подач экрана, которые можно открыть, `id` есть.
  SubmissionItem? itemOf(String submissionId) {
    for (final item in all) {
      if (item.submission.id == submissionId) return item;
    }

    return null;
  }

  @override
  List<Object?> get props => [caseEntity, active, answered, all];
}
