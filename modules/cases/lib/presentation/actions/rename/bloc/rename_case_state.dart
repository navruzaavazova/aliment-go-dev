part of 'rename_case_bloc.dart';

class RenameCaseState extends Equatable {
  const RenameCaseState({
    required this.initial,
    required this.text,
    required this.hasCustomTitle,
    this.isSaving = false,
  });

  /// Название при открытии шита.
  final String initial;
  final String text;

  /// Название своё — есть «Вернуть название из плана».
  final bool hasCustomTitle;

  final bool isSaving;

  bool get canSave => text != initial && !isSaving;

  RenameCaseState copyWith({String? text, bool? isSaving}) => RenameCaseState(
    initial: initial,
    text: text ?? this.text,
    hasCustomTitle: hasCustomTitle,
    isSaving: isSaving ?? this.isSaving,
  );

  @override
  List<Object?> get props => [initial, text, hasCustomTitle, isSaving];
}
