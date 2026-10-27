import 'package:flutter/material.dart';
import 'package:ui_kit/buttons/app_button.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Почему список пуст. В alimentgo — `search` и `offline` (SPEC §4).
enum EmptyKind {
  /// Ничего нет: список дел пуст, поиск ничего не нашёл.
  search,

  /// Под применённые фильтры ничего не подошло.
  ///
  /// В alimentgo не используется (SPEC §4): галерея и снимки его не показывают, в экранах не брать.
  filters,

  /// Нет соединения — данные не пришли вовсе.
  offline,
}

/// Пустое состояние списка: что случилось и что с этим делать.
///
/// Действие обязательно: пустое состояние без выхода — дефект
/// (SPEC §7, правило 14). Исключение (D60) — пустой поиск при видимом поле
/// поиска: выход — само поле, там [text] и действие можно не задавать.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.text,
    this.actionLabel,
    this.onAction,
    this.illustration = EmptyKind.search,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  }) : assert(
         (actionLabel == null) == (onAction == null),
         'actionLabel и onAction задаются вместе',
       ),
       assert(
         secondaryLabel == null || actionLabel != null,
         'второе действие — только при основном',
       );

  static const double _circleSize = 76;
  static const double _iconSize = 32;
  static const double _gap = 10;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 40,
    vertical: 14,
  );

  final EmptyKind illustration;
  final String title;

  /// Пояснение под заголовком; `null` — только заголовок (пустой поиск).
  final String? text;

  /// Основное действие; `null` — только у пустого поиска (D60).
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Второй, необязательный выход: «Вернуться к делу» у ошибки загрузки S6–S9.
  /// Текстовая кнопка — чтобы не спорить с основной.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final text = this.text;
    final action = actionLabel;
    final secondary = secondaryLabel;

    return Padding(
      padding: _padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: _circleSize,
            height: _circleSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.containerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _iconOf(illustration),
              size: _iconSize,
              color: colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: _gap),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AlgTypography.emptyTitle.copyWith(color: colors.onSurface),
          ),
          if (text != null) ...<Widget>[
            const SizedBox(height: _gap),
            Text(
              text,
              textAlign: TextAlign.center,
              style: AlgTypography.emptyText.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
          if (action != null) ...<Widget>[
            const SizedBox(height: _gap + 4),
            AppButton(
              label: action,
              onTap: onAction,
              variant: ButtonVariant.primaryGlow,
              size: ButtonSize.md50,
              expanded: false,
            ),
          ],
          if (secondary != null) ...<Widget>[
            const SizedBox(height: 2),
            AppButton(
              label: secondary,
              onTap: onSecondary,
              variant: ButtonVariant.text,
              size: ButtonSize.sm46,
              expanded: false,
            ),
          ],
        ],
      ),
    );
  }

  static IconData _iconOf(EmptyKind kind) => switch (kind) {
    EmptyKind.search => AlgIcons.emptySearch,
    EmptyKind.filters => AlgIcons.emptyFilters,
    EmptyKind.offline => AlgIcons.emptyOffline,
  };
}
