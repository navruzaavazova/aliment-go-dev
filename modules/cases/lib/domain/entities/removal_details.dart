import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Плашка диалога удаления — что пропадёт вместе с делом (SPEC AG-0031 §3).
/// Нулевые строки не показываются.
class RemovalDetails extends Equatable {
  const RemovalDetails({
    this.planVersion,
    this.documents = 0,
    this.submissions = 0,
    this.hasHistory = false,
    this.draftStep,
  });

  /// Из сводки дела (`digest`, AG-0031) — одна и на S2, и на S3.
  /// У черновика с анкетой на устройстве ([draftStep]) — одна строка
  /// «Анкета, N из 6». Черновик без анкеты здесь — как дело (⏳ Д-118).
  factory RemovalDetails.of(CaseSummary summary, {IntakeProgress? draftStep}) {
    if (summary.status == CaseStatus.draft && draftStep != null) {
      return RemovalDetails(draftStep: draftStep);
    }

    final digest = summary.digest;

    return RemovalDetails(
      planVersion: digest.planVersion,
      documents: digest.documents,
      submissions: digest.submissions,
      hasHistory: true,
    );
  }

  /// Анкета без дела (Д-107): «Анкета, N из 6 шагов».
  factory RemovalDetails.ofLocalDraft({required IntakeProgress step}) =>
      RemovalDetails(draftStep: step);

  /// «План, версия N»; `null` — плана нет.
  final int? planVersion;

  /// «N документов».
  final int documents;

  /// «N подач и их сроки».
  final int submissions;

  /// «История и факты дела» — у всякого дела на сервере.
  final bool hasHistory;

  /// «Анкета, N из 6 шагов».
  final IntakeProgress? draftStep;

  @override
  List<Object?> get props => [
    planVersion,
    documents,
    submissions,
    hasHistory,
    draftStep,
  ];
}
