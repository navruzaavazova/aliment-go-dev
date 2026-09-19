import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Кегль ссылки: ссылка в потоке экрана или под кнопкой диалога.
enum TextLinkSize {
  /// Ссылка в потоке экрана: «Забыли пароль?», «Отправить код повторно».
  chip(AlgTypography.chip),

  /// Ссылка под кнопкой диалога: «Вернуться ко входу».
  caption(AlgTypography.caption);

  const TextLinkSize(this.textStyle);

  final TextStyle textStyle;
}

/// Ссылка-действие без рамки и заливки: «Забыли пароль?», «Отправить код
/// повторно», «Вернуться ко входу».
///
/// На вид — только текст `accentText`, но зона нажатия не меньше
/// [AlgShapes.minTouch] (design.md §10). `AppButton` с вариантом `text`
/// сюда не годится: у него своё начертание и приглушённый цвет, а ссылка
/// акцентная и мельче.
///
/// Ширина — по тексту: куда прижать ссылку, решает экран (`Align`).
/// Выключенная ссылка ([onTap] — `null`) не нажимается и красится
/// `onSurfaceDisabled` — повтор кода, пока идёт отсчёт.
class TextLink extends StatelessWidget {
  const TextLink({
    required this.label,
    required this.onTap,
    this.size = TextLinkSize.chip,
    this.textAlign = TextAlign.center,
    super.key,
  });

  final String label;

  /// `null` — ссылка выключена.
  final VoidCallback? onTap;

  final TextLinkSize size;

  /// Выравнивание строк, если подпись перенеслась (крупный шрифт).
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final action = onTap;

    return Semantics(
      button: true,
      enabled: action != null,
      child: GestureDetector(
        onTap: action,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AlgShapes.minTouch,
            minHeight: AlgShapes.minTouch,
          ),
          // Оба фактора: без них `Center` в строке растянулся бы на всю её
          // высоту, а зона нажатия — это «текст, но не меньше 48», не больше.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              textAlign: textAlign,
              style: size.textStyle.copyWith(
                color: action == null
                    ? colors.onSurfaceDisabled
                    : colors.accentText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
