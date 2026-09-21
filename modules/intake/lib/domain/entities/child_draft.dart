import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'child_draft.g.dart';

/// Ребёнок в черновике (S4.2). В отличие от [Child] оба поля могут быть
/// пустыми: карточку добавляют раньше, чем заполняют.
///
/// Порядок карточек — порядок ввода, сортировки нет: он совпадает
/// с порядком в шапке документа.
@JsonSerializable(fieldRename: FieldRename.snake)
class ChildDraft extends Equatable {
  const ChildDraft({this.fullName, this.birthDate});

  factory ChildDraft.fromJson(Map<String, dynamic> json) =>
      _$ChildDraftFromJson(json);

  final String? fullName;

  @DateOnlyNullableJson()
  final DateTime? birthDate;

  /// Заполнен полностью — только такого ребёнка можно отправить в факты.
  /// Пустое или пробельное ФИО — не заполнено.
  bool get isComplete => toChild() != null;

  /// Готовая доменная модель или `null`, если карточку не дозаполнили.
  Child? toChild() {
    final name = fullName?.trim();
    final date = birthDate;

    if (name == null || name.isEmpty || date == null) return null;

    return Child(fullName: name, birthDate: date);
  }

  Map<String, dynamic> toJson() => _$ChildDraftToJson(this);

  @override
  List<Object?> get props => [fullName, birthDate];
}
