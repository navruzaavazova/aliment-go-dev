import 'package:equatable/equatable.dart';

/// Поле S4.2: ФИО или дата рождения конкретного ребёнка либо список целиком
/// («Добавьте хотя бы одного ребёнка»).
///
/// Ребёнок — по локальному id карточки, а не по индексу: удаление первой
/// карточки не должно перепутать ошибки и поля остальных.
sealed class ChildrenField extends Equatable {
  const ChildrenField();

  @override
  List<Object?> get props => [];
}

final class ChildNameField extends ChildrenField {
  const ChildNameField(this.childId);

  final int childId;

  @override
  List<Object?> get props => [childId];
}

final class ChildBirthDateField extends ChildrenField {
  const ChildBirthDateField(this.childId);

  final int childId;

  @override
  List<Object?> get props => [childId];
}

/// Список детей целиком — ошибка «ни одного ребёнка» под «Добавить ребёнка».
final class ChildrenListField extends ChildrenField {
  const ChildrenListField();
}
