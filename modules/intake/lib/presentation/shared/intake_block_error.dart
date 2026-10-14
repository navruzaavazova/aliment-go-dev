import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:intake/presentation/shared/intake_error.dart';
import 'package:intake/presentation/shared/intake_error_text.dart';
import 'package:ui_kit/ui_kit.dart';

/// Ошибка под блоком без поля — под «Добавить ребёнка» (S4.2), под выбором
/// размера алиментов (S4.3), под реквизитами ответа S4.5b (AG-0026). Вид
/// тот же, что у ошибки под полем кита.
class IntakeBlockError extends StatelessWidget {
  const IntakeBlockError(this.error, {this.text, super.key});

  /// Отступ от блока — как у ошибки под полем `AppTextField`.
  static const double _gap = 6;

  final IntakeError error;

  /// Текст вместо словарного — ответ сервера у `IntakeError.rejected`.
  final String? text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _gap),
    child: Text(
      text ?? error.textOf(context.locale),
      style: AlgTypography.hint.copyWith(color: context.alg.error),
    ),
  );
}
