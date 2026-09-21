import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:ui_kit/ui_kit.dart';

/// Текстовое поле анкеты: `AppTextField` с ошибкой шага.
///
/// С ошибкой поле красное и объясняет, зачем оно нужно. Клавиатура ведёт
/// по полям «далее» — порядок обхода совпадает с порядком на экране.
class IntakeTextField extends StatelessWidget {
  const IntakeTextField({
    required this.controller,
    required this.onChanged,
    this.label,
    this.hint,
    this.error,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  /// Подпись над полем. Без неё — когда подпись рисует обёртка
  /// (`UnknownAnswerField`).
  final String? label;

  final String? hint;
  final IntakeError? error;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    label: label,
    hint: hint,
    state: error == null ? FieldState.normal : FieldState.error,
    errorText: error?.textOf(context.locale),
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    onChanged: onChanged,
  );
}
