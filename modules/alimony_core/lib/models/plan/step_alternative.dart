import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'step_alternative.g.dart';

/// Вариант «или» внутри шага (`PlanStep.alternatives[]`, D74): выбор пути
/// из двух.
@JsonSerializable(fieldRename: FieldRename.snake)
class StepAlternative extends Equatable {
  const StepAlternative({
    required this.title,
    required this.body,
    this.documents = const [],
  });

  factory StepAlternative.fromJson(Map<String, dynamic> json) =>
      _$StepAlternativeFromJson(json);

  /// Свободный текст модели — та же категория, что `PlanStep.title` (D6).
  final String title;

  /// Свободный текст модели, ≤ 600 символов (D6).
  final String body;

  /// Id документов каталога этого варианта.
  final List<String> documents;

  Map<String, dynamic> toJson() => _$StepAlternativeToJson(this);

  @override
  List<Object?> get props => [title, body, documents];
}
