import 'package:equatable/equatable.dart';

/// Ближайший срок среди подач, где он идёт.
class SubmissionDue extends Equatable {
  const SubmissionDue({required this.date, required this.kind});

  final DateTime date;
  final SubmissionDueKind kind;

  @override
  List<Object?> get props => [date, kind];
}

/// Чей срок: ответа пристава (или решения по 157 УК) или жалобы на отказ.
enum SubmissionDueKind { response, appeal }
