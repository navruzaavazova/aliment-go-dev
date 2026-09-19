import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Подпись со ссылкой: «Продолжая, вы соглашаетесь с политикой
/// конфиденциальности», «Уже есть аккаунт? Войти».
///
/// [link] ищется в [text] как подстрока и красится `accentText`, остальное —
/// `caption` `onSurfaceMuted`. Нажимается вся строка, и зона нажатия не меньше
/// [AlgShapes.minTouch]: ссылка в подписи одна, а попадать пальцем в пару
/// слов кеглем 12 — промах через раз.
///
/// Ссылка в тексте не нашлась — строка рисуется без выделения, но нажатие
/// остаётся: строки правят люди, и опечатка в словаре не должна отнимать
/// действие.
class LinkedText extends StatelessWidget {
  const LinkedText({
    required this.text,
    required this.link,
    required this.onTap,
    this.textAlign = TextAlign.center,
    super.key,
  });

  final String text;

  /// Часть [text], которая выглядит ссылкой.
  final String link;

  final VoidCallback onTap;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final style = AlgTypography.caption.copyWith(color: colors.onSurfaceMuted);
    final start = link.isEmpty ? -1 : text.indexOf(link);

    final content = start < 0
        ? Text(text, textAlign: textAlign, style: style)
        : Text.rich(
            TextSpan(
              style: style,
              children: <InlineSpan>[
                TextSpan(text: text.substring(0, start)),
                TextSpan(
                  text: link,
                  style: style.copyWith(color: colors.accentText),
                ),
                TextSpan(text: text.substring(start + link.length)),
              ],
            ),
            textAlign: textAlign,
          );

    // MergeSemantics: скринридер читает строку целиком одним узлом-кнопкой,
    // а не три куска текста и отдельное нажатие.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AlgShapes.minTouch),
            child: Center(heightFactor: 1, child: content),
          ),
        ),
      ),
    );
  }
}
