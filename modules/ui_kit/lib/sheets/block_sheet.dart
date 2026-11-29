import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/block_row.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Шит спецблоков «Что ещё можно сделать» (AG-0051, SPEC §3): строки
/// [BlockRow] на одной стеклянной подложке через волосяную линию
/// `outlineVariant`, без капса со счётчиком и без «Ещё N» — все строки
/// сразу, тело прокручивается.
///
/// Обвязка — [SheetFrame], как у остальных листов кита. Порядок строк
/// задаёт экран.
///
/// Как виджет — сам лист (галерея, снимки). Показ — `BlockSheet(…).show(context)`:
/// нажатие на строку (у закрытой — и «Пройти заново») закрывает лист с её
/// значением, крестик, скрим и системная «назад» — с `null`.
class BlockSheet<T extends Object> extends StatelessWidget {
  const BlockSheet({
    required this.title,
    required this.items,
    required this.closeSemanticsLabel,
    this.onSelected,
    this.onClose,
    super.key,
  });

  final String title;

  /// Строки в порядке показа.
  final List<BlockSheetItem<T>> items;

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

      return BlockSheet<T>(
        title: title,
        items: items,
        onSelected: (value) => close(value, () => onSelected?.call(value)),
        onClose: () => close(null, onClose),
        closeSemanticsLabel: closeSemanticsLabel,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return SheetFrame(
      title: title,
      onClose: onClose,
      closeSemanticsLabel: closeSemanticsLabel,
      // Подложка листа непрозрачная — размывать под стеклом нечего.
      child: GlassPanel(
        isBlurred: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (final (index, item) in items.indexed) ...<Widget>[
              if (index > 0) _Hairline(color: colors.outlineVariant),
              BlockRow(
                title: item.title,
                subtitle: item.subtitle,
                state: item.isClosed
                    ? BlockRowState.closed
                    : BlockRowState.notStarted,
                onTap: onSelected == null
                    ? null
                    : () => onSelected?.call(item.value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Строка [BlockSheet]: блок не начат — шеврон, закрыт — приглушённое
/// название и «Пройти заново».
class BlockSheetItem<T> {
  const BlockSheetItem({
    required this.value,
    required this.title,
    this.subtitle,
    this.isClosed = false,
  });

  final T value;

  final String title;

  /// Пояснение не начатого блока или причина закрытия; `null` — строка
  /// из одного названия.
  final String? subtitle;

  final bool isClosed;
}

class _Hairline extends StatelessWidget {
  const _Hairline({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: const SizedBox(height: 1, width: double.infinity),
  );
}
