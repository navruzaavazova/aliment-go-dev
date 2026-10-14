import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Вопрос анкеты: подпись `label` над ответом — чипами, полями или списком
/// (S4.4, S4.6).
class IntakeQuestion extends StatelessWidget {
  const IntakeQuestion({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: <Widget>[
      Text(
        title,
        style: AlgTypography.label.copyWith(color: context.alg.onSurface),
      ),
      const SizedBox(height: FieldLabel.gap),
      child,
    ],
  );
}
