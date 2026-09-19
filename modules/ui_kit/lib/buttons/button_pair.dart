import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';

/// Две кнопки рядом, пока обе подписи помещаются в половину ширины, иначе —
/// друг под другом во всю ширину.
///
/// Кнопка кита однострочная и длинную подпись обрезает многоточием; при
/// крупном системном шрифте в половине строки терялась половина слова.
/// Столбик честнее обрезки: действие читается целиком. Ширина подписи
/// меряется по самим кнопкам — их тексту и стилю, с учётом `textScaler`.
class ButtonPair extends StatelessWidget {
  const ButtonPair({
    required this.start,
    required this.end,
    this.isEndOnTop = false,
    this.gap = _defaultGap,
    super.key,
  });

  static const double _defaultGap = 8;

  /// Поле от подписи до края кнопки, ниже которого подпись считается
  /// не поместившейся.
  static const double _labelInset = 12;

  /// Левая кнопка в строке.
  final AppButton start;

  /// Правая кнопка в строке.
  final AppButton end;

  /// В столбике сверху — правая кнопка: у липкой панели главное действие
  /// справа, и в столбике оно остаётся первым.
  final bool isEndOnTop;

  final double gap;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final half = (constraints.maxWidth - gap) / 2;
        final fits = <AppButton>[start, end].every(
          (button) => _labelWidth(button, textScaler) + _labelInset * 2 <= half,
        );

        if (fits) {
          return Row(
            children: <Widget>[
              Expanded(child: start),
              SizedBox(width: gap),
              Expanded(child: end),
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isEndOnTop) end else start,
            SizedBox(height: gap),
            if (isEndOnTop) start else end,
          ],
        );
      },
    );
  }

  static double _labelWidth(AppButton button, TextScaler textScaler) {
    final painter = TextPainter(
      text: TextSpan(
        text: button.label,
        style: button.labelStyle ?? button.size.textStyle,
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();

    return width;
  }
}
