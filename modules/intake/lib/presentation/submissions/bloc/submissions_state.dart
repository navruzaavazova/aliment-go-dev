part of 'submissions_bloc.dart';

/// Состояние S4.5: полей нет, только сохранение и отправка в полёте.
class SubmissionsState extends Equatable {
  const SubmissionsState({this.isSaving = false});

  final bool isSaving;

  @override
  List<Object?> get props => <Object?>[isSaving];
}
