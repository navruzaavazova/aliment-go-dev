import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Кнопка-инструкция в шаге (SPEC AG-0047 §3, слот `StepCard.howTo`):
/// строка во всю ширину — `menu_book`, подпись и шеврон. Тап открывает шит
/// с пошаговой инструкцией клиента (`HowToSheet`).
///
/// Нейтральная — не спорит со строкой документа и с переходом «Перейти
/// к блоку» (у того тинт primary). Подпись переносится, без многоточия;
/// высота не меньше [AlgShapes.minTouch].
class HowToRow extends StatelessWidget {
  const HowToRow({required this.label, required this.onTap, super.key});

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _radius = 14;
  static const double _iconSize = 18;
  static const double _chevronSize = 20;
  static const double _gap = 8;

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.neutralTintFill,
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlgShapes.minTouch,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  Icon(
                    AlgIcons.menuBook,
                    size: _iconSize,
                    color: colors.accentText,
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Text(
                      label,
                      style: AlgTypography.chip.copyWith(
                        color: colors.accentText,
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Icon(
                    AlgIcons.chevronRight,
                    size: _chevronSize,
                    color: colors.onSurfaceMuted,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
