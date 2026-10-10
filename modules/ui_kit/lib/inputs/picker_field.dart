import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/icon_action.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/field_label.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Поле выбора из справочника (design.md §5.2): как `AppTextField`, но
/// с иконкой слева, двумя строками и `expand_more` справа — ОСП на S4.4, S3.
///
/// Нажимается всё поле, зона не меньше [AlgShapes.minTouch]. Что откроется
/// по нажатию — шит или экран справочника, — решает экран, поле только
/// сообщает о нажатии. Пустое поле показывает приглушённую [hint].
///
/// Необязательный выбор снимается крестиком: с [onClear] у выбранного значения
/// справа вместо `expand_more` — `close` с зоной [AlgShapes.minTouch] (регион
/// на S4.4). Нажатие на остальное поле по-прежнему открывает выбор.
class PickerField extends StatelessWidget {
  const PickerField({
    required this.icon,
    required this.hint,
    required this.onTap,
    this.label,
    this.value,
    this.caption,
    this.onClear,
    this.clearLabel,
    super.key,
  }) : assert(
         (onClear == null) == (clearLabel == null),
         'Крестику нужна подпись для скринридера',
       );

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 12,
  );
  static const double _gap = 12;
  static const double _captionGap = 2;

  /// Иконка слева: `AlgIcons.location` у ОСП.
  final IconData icon;

  /// Подпись над полем.
  final String? label;

  /// Выбранное: первая строка. `null` — ничего не выбрано, видна [hint].
  final String? value;

  /// Вторая строка под выбранным: код, город, адрес.
  final String? caption;

  /// Что показать, пока ничего не выбрано.
  final String hint;

  final VoidCallback onTap;

  /// Сброс выбранного. `null` — выбор не снимается, крестика нет.
  final VoidCallback? onClear;

  /// Что делает крестик: «Сбросить регион». Обязательна вместе с [onClear].
  final String? clearLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final selected = value;
    final details = caption;
    final clear = onClear;
    final clearAction = selected != null && clear != null ? clear : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (label case final text?) FieldLabel(text),
        Stack(
          children: <Widget>[
            Semantics(
              button: true,
              label: <String?>[
                label,
                selected ?? hint,
                details,
              ].nonNulls.join(', '),
              // Строки поля читаются одной подписью; нажатие — здесь же, иначе
              // `excludeSemantics` унёс бы и действие детектора.
              onTap: onTap,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onTap,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppTextField.defaultHeight,
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.containerLow,
                      borderRadius: BorderRadius.circular(
                        AlgShapes.radiusField,
                      ),
                      border: Border.all(color: colors.outline),
                    ),
                    child: Padding(
                      padding: _padding,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            icon,
                            size: AlgShapes.iconSm,
                            color: colors.onSurfaceMuted,
                          ),
                          const SizedBox(width: _gap),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Text(
                                  selected ?? hint,
                                  style: selected == null
                                      ? AlgTypography.field.copyWith(
                                          color: colors.onSurfaceMuted,
                                        )
                                      : AlgTypography.fieldFilled.copyWith(
                                          color: colors.onSurface,
                                        ),
                                ),
                                if (selected != null &&
                                    details != null) ...<Widget>[
                                  const SizedBox(height: _captionGap),
                                  Text(
                                    details,
                                    style: AlgTypography.caption.copyWith(
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: _gap),
                          // Под крестиком — пустое место того же размера, что
                          // у стрелки: текст обрывается там же.
                          if (clearAction == null)
                            Icon(
                              AlgIcons.expandMore,
                              size: AlgShapes.iconSm,
                              color: colors.onSurfaceMuted,
                            )
                          else
                            const SizedBox(width: AlgShapes.iconSm),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Крестик поверх поля, а не внутри: у него своё действие
            // и своя подпись, а поле читается скринридеру одной кнопкой.
            if (clearAction != null)
              Positioned(
                top: 0,
                right: 0,
                bottom: 0,
                child: Center(
                  child: IconAction(
                    icon: AlgIcons.close,
                    onTap: clearAction,
                    semanticLabel: clearLabel ?? '',
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
