import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';

/// Что открыть в форме правки S4.5b-edit: подача дела [submission] с её
/// документом каталога и треком; [focus] — куда встать.
class SubmissionEditRequest extends Equatable {
  const SubmissionEditRequest({
    required this.caseId,
    required this.submission,
    this.document,
    this.track,
    this.focus = SubmissionEditFocus.none,
  });

  final String caseId;
  final Submission submission;

  /// `null` — документа нет в текущей версии каталога.
  final CatalogItem? document;

  /// `null` — трека нет.
  final SubmissionTrack? track;

  final SubmissionEditFocus focus;

  @override
  List<Object?> get props => [caseId, submission, document, track, focus];
}
