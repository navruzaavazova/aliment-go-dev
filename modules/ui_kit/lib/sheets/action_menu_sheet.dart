import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/lists/sheet_action_row.dart';
import 'package:ui_kit/sheets/sheet_frame.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';

/// Шит действий с объектом (AG-0031, «Действия с делом»): заголовок —
/// чего касается, пояснение — подпись (должник), строки [SheetActionRow]
/// на стекле через грань `outlineVariant`.
///
/// Обвязка — [SheetFrame], как у остальных листов кита: тот же радиус,
/// отступы и крестик.
///
/// Как виджет — сам лист (галерея, снимки). Показ — `ActionMenuSheet(…).show(context)`:
/// нажатие на строку закрывает лист с её значением, крестик, скрим
/// и системная «назад» — с `null`.
class ActionMenuSheet<T extends Object> extends StatelessWidget {
  const ActionMenuSheet({
    required this.title,
    required this.items,
    required this.closeSemanticsLabel,
    this.message,
    this.onSelected,
    this.onClose,
    super.key,
  });

  final String title;

  /// Подпись под заголовком; `null` — нет.
  final String? message;

  final List<ActionMenuItem<T>> items;
  final ValueChanged<T>? onSelected;
  final VoidCallback? onClose;
  final String closeSemanticsLabel;

  Future<T?> show(BuildContext context) => SheetFrame.show<T>(
    context,
    builder: (sheetContext) {
      void close(T? value) => Navigator.of(sheetContext).pop(value);

      return ActionMenuSheet<T>(
        title: title,
        message: message,
        items: items,
        onSelected: (value) {
          onSelected?.call(value);
          close(value);
        },
        onClose: () {
          onClose?.call();
          close(null);
        },
        closeSemanticsLabel: closeSemanticsLabel,
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;

    return SheetFrame(
      title: title,
      message: message,
      onClose: onClose,
      closeSemanticsLabel: closeSemanticsLabel,
      child: GlassPanel(
        isBlurred: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (final (index, item) in items.indexed) ...<Widget>[
              if (index > 0) Divider(height: 1, color: colors.outlineVariant),
              SheetActionRow(
                icon: item.icon,
                label: item.label,
                hint: item.isEnabled ? null : item.hint,
                isDestructive: item.isDestructive,
                onTap: item.isEnabled && onSelected != null
                    ? () => onSelected?.call(item.value)
                    : null,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Пункт [ActionMenuSheet].
class ActionMenuItem<T> {
  const ActionMenuItem({
    required this.value,
    required this.icon,
    required this.label,
    this.isEnabled = true,
    this.hint,
    this.isDestructive = false,
  });

  final T value;
  final IconData icon;
  final String label;
  final bool isEnabled;

  /// Почему пункт неактивен — `caption` под подписью.
  final String? hint;

  /// `error`, последним; перед ним — грань, как между всеми строками.
  final bool isDestructive;
}
