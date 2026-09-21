import 'package:common_base/localization.dart';
import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/text_link.dart';
import 'package:ui_kit/inputs/app_text_field.dart';
import 'package:ui_kit/inputs/field_label.dart';

/// Необязательное поле со ссылкой «Не знаю» справа (SPEC §4, design.md §4).
///
/// «Не знаю» — законный ответ, а не пустота: поле показывает «Не знаю»
/// приглушённым, ссылка рядом меняется на «Ввести». Вернуть поле для ввода
/// можно и ссылкой, и нажатием на само поле.
///
/// Подпись рисует обёртка, а [field] приходит без неё: ссылка встаёт
/// по центру коробки поля, а не всей колонки — так её не сдвигают ни крупный
/// шрифт подписи, ни строка ошибки под полем. Зона нажатия ссылки ≥ 48.
///
/// Что значат «не знаю» и «пусто» для данных, решает экран: обёртка только
/// показывает состояние [isUnknown] и сообщает о нажатиях.
class UnknownAnswerField extends StatelessWidget {
  const UnknownAnswerField({
    required this.label,
    required this.isUnknown,
    required this.onUnknownTap,
    required this.onEnterTap,
    required this.field,
    super.key,
  });

  static const double _gap = 12;

  /// Подпись над полем: «Фактический адрес · необязательно».
  final String label;

  /// Проставлено «Не знаю»: вместо [field] — приглушённое «Не знаю».
  final bool isUnknown;

  /// «Не знаю» нажато.
  final VoidCallback onUnknownTap;

  /// «Ввести» или нажатие на поле с «Не знаю».
  final VoidCallback onEnterTap;

  /// Само поле без подписи: `AppTextField`, `DateField`.
  final Widget field;

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        FieldLabel(label),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(
              child: isUnknown ? _UnknownValue(onTap: onEnterTap) : field,
            ),
            const SizedBox(width: _gap),
            SizedBox(
              height: AppTextField.defaultHeight,
              child: Center(
                child: TextLink(
                  label: isUnknown ? locale.kitUnknownEnter : locale.kitUnknown,
                  onTap: isUnknown ? onEnterTap : onUnknownTap,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Поле в состоянии «Не знаю»: вид обычного поля, внутри приглушённое
/// «Не знаю» (подсказка `AppTextField`). Не редактируется и не берёт фокус —
/// нажатие возвращает ввод.
class _UnknownValue extends StatelessWidget {
  const _UnknownValue({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unknown = context.locale.kitUnknown;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      // Скринридер читает «Не знаю» как значение, а нажимает ссылку «Ввести»
      // рядом: второе нажимаемое поле он прочитал бы как отдельную кнопку.
      excludeFromSemantics: true,
      child: Semantics(
        label: unknown,
        excludeSemantics: true,
        child: IgnorePointer(
          child: AppTextField(hint: unknown, readOnly: true),
        ),
      ),
    );
  }
}
