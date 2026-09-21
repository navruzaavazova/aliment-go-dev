import 'package:json_annotation/json_annotation.dart';

/// Как подавали документ (`Facts.submissions[].channel`), S4.5.
enum SubmissionChannel {
  @JsonValue('in_person')
  inPerson,
  @JsonValue('post')
  post,

  /// Значение, которого нет в контракте этой версии: разбор не падает (D15).
  unknown,
}
