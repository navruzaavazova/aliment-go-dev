import 'package:flutter/material.dart';
import 'package:ui_kit/cards/summary_card.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Спокойное итоговое состояние экрана — S8 «Действий не требуется» (D74,
/// макет AG-0035, П9): зелёная галочка в круге 64, заголовок `h1` по центру
/// и под ним суть на стекле.
///
/// Не `AlertCard` и не `EmptyState`: это не остановка и не ошибка — делать
/// ничего не нужно.
class CalmState extends StatelessWidget {
  const CalmState({required this.title, this.text, super.key});

  static const EdgeInsets _heroPadding = EdgeInsets.fromLTRB(20, 36, 20, 20);
  static const double _circleSize = 64;
  static const double _iconSize = 32;
  static const double _titleGap = 10;

  final String title;

  /// Суть — `summary` плана от модели; `null` — без карточки.
  final String? text;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final summary = text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: _heroPadding,
          child: Column(
            children: <Widget>[
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.tintOf(colors.success),
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.borderOf(colors.success)),
                  ),
                  child: SizedBox.square(
                    dimension: _circleSize,
                    child: Icon(
                      AlgIcons.taskAlt,
                      size: _iconSize,
                      color: colors.success,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: _titleGap),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AlgTypography.h1.copyWith(color: colors.onSurface),
                ),
              ),
            ],
          ),
        ),
        if (summary != null) SummaryCard(text: summary),
      ],
    );
  }
}
