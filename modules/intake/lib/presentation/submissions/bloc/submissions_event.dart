part of 'submissions_bloc.dart';

sealed class SubmissionsEvent extends BaseEvent {
  const SubmissionsEvent();
}

/// «Ничего не подавали — к ситуации».
final class SubmissionsSubmittedEvent extends SubmissionsEvent {
  const SubmissionsSubmittedEvent();
}
