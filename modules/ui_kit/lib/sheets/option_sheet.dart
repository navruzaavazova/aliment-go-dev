import 'package:flutter/material.dart';
import 'package:ui_kit/lists/sheet_option_row.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';

/// Модальный лист выбора одного значения из короткого списка (AG-0026,
/// «Суть ответа» на S4.5b): заголовок, крестик и радио-строки
/// [SheetOptionRow] по [options].
///
/// Для длинных справочников с поиском (регион на S4.4) — не лист, а экран.
/// Как виджет — сам лист (галерея, снимки). Показ — `OptionSheet(…).show(context)`:
/// нажатие на строку закрывает лист с её значением, крестик, скрим
/// и системная «назад» — с `null`.
class OptionSheet<T extends Object> extends StatelessWidget {
  const OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.closeSemanticsLabel,
    this.onSelected,
    this.onClose,
    super.key,
  });

  static const double _gap = 6;

  final String title;

  /// Значение и подпись строки в порядке показа.
  final List<(T, String)> options;

  /// Отмеченное значение; `null` — ничего не выбрано.
  final T? selected;

  /// Нажатие на строку. При показе через [show] лист после него
  /// закрывается сам со значением строки.
  final ValueChanged<T>? onSelected;

  /// Крестик; при показе лист закрывается сам с `null`.
  final VoidCallback? onClose;

  /// Что делает крестик — для скринридера.
  final String closeSemanticsLabel;

  /// Показывает лист поверх приложения и ждёт выбора. `null` — закрыли
  /// крестиком, тапом по скриму или системной «назад».
  Future<T?> show(BuildContext context) => SheetFrame.show<T>(
    context,
    builder: (sheetContext) {
      void close(T? value, VoidCallback? callback) {
        callback?.call();
        Navigator.of(sheetContext).pop(value);
      }

      return OptionSheet<T>(
        title: title,
        options: options,
        selected: selected,
        onSelected: (value) => close(value, () => onSelected?.call(value)),
        onClose: () => close(null, onClose),
        closeSemanticsLabel: closeSemanticsLabel,
      );
    },
  );

  @override
  Widget build(BuildContext context) => SheetFrame(
    title: title,
    onClose: onClose,
    closeSemanticsLabel: closeSemanticsLabel,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (final (index, (value, label)) in options.indexed) ...<Widget>[
          if (index > 0) const SizedBox(height: _gap),
          SheetOptionRow(
            label: label,
            selected: value == selected,
            onTap: onSelected == null ? null : () => onSelected?.call(value),
          ),
        ],
      ],
    ),
  );
}
