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
/// (SPEC §7, правило 14).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.text,
    required this.actionLabel,
    required this.onAction,
    this.illustration = EmptyKind.search,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  static const double _circleSize = 76;
  static const double _iconSize = 32;
  static const double _gap = 10;

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 40,
    vertical: 14,
  );

  final EmptyKind illustration;
  final String title;
  final String text;

  final String actionLabel;
  final VoidCallback onAction;

  /// Второй, необязательный выход: у офлайна — «Открыть сохранённые».
  /// Текстовая кнопка — чтобы не спорить с основной.
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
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
          const SizedBox(height: _gap),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AlgTypography.emptyText.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: _gap + 4),
          AppButton(
            label: actionLabel,
            onTap: onAction,
            variant: ButtonVariant.primaryGlow,
            size: ButtonSize.md50,
            expanded: false,
          ),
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
