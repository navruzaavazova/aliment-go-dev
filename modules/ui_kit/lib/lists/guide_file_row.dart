import 'package:flutter/material.dart';
import 'package:ui_kit/feedback/spinner.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Состояние строки PDF-инструкции (SPEC AG-0047 §4).
enum GuideFileState {
  /// Файла на устройстве нет: справа `download`.
  idle,

  /// Скачивается: справа индикатор, строка не нажимается.
  downloading,

  /// Файл на устройстве: справа «Открыть» — системный просмотр.
  downloaded,

  /// Не скачалось: вторая строка `error`, рамка error, справа «Повторить».
  failed,
}

/// Строка PDF-инструкции клиента в шаге (SPEC AG-0047 §4, слот
/// `StepCard.guide`): «Скачать инструкцию по иску (PDF)» · «PDF · 1,2 МБ ·
/// для вас, в суд не подаётся».
///
/// Не `DocRow`: справочный файл не должны принять за документ к подаче —
/// рамка `outline`, иконка `picture_as_pdf` на тинте error, подпись «в суд
/// не подаётся». Высота не меньше 60, нажимается целиком; тексты под
/// состояние ([title], [subtitle], [actionLabel]) готовит экран, строка
/// рисует состояние [state]. В [GuideFileState.downloading] нажатия нет.
///
/// Скринридер: кнопка «{заголовок}, {вторая строка}» (и «, {действие}»).
class GuideFileRow extends StatelessWidget {
  const GuideFileRow({
    required this.title,
    required this.subtitle,
    required this.state,
    required this.onTap,
    this.actionLabel,
    super.key,
  });

  static const double _minHeight = 60;
  static const double _radius = 14;
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(10, 9, 14, 9);
  static const double _plate = 36;
  static const double _plateRadius = 10;
  static const double _gap = 12;
  static const double _lineGap = 2;

  final String title;

  /// Вторая строка: «PDF · 1,2 МБ · для вас…», «Скачивается…», «Скачано ·
  /// 1,2 МБ», «Не скачалось. Проверьте интернет».
  final String subtitle;
  final GuideFileState state;

  /// «Открыть» у [GuideFileState.downloaded], «Повторить» у
  /// [GuideFileState.failed]; в других состояниях не рисуется.
  final String? actionLabel;

  /// Скачать, открыть или повторить — по [state]; в
  /// [GuideFileState.downloading] не вызывается.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final isFailed = state == GuideFileState.failed;
    final isBusy = state == GuideFileState.downloading;
    final action = actionLabel;
    final showsAction =
        action != null && (state == GuideFileState.downloaded || isFailed);
    final tap = isBusy ? null : onTap;

    final trailing = switch (state) {
      GuideFileState.idle => Icon(
        AlgIcons.download,
        size: AlgShapes.iconSm,
        color: colors.accentText,
      ),
      GuideFileState.downloading => Spinner(
        color: colors.onSurfaceMuted,
        size: AlgShapes.iconSm,
      ),
      GuideFileState.downloaded || GuideFileState.failed =>
        showsAction
            ? Text(
                action,
                style: AlgTypography.chip.copyWith(color: colors.accentText),
              )
            : null,
    };

    return Semantics(
      button: tap != null,
      label: <String>[title, subtitle, if (showsAction) action].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: tap,
        behavior: HitTestBehavior.opaque,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            border: Border.all(
              color: isFailed ? colors.borderOf(colors.error) : colors.outline,
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: _minHeight,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: _padding,
              child: Row(
                children: <Widget>[
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.tintOf(colors.error),
                      borderRadius: BorderRadius.circular(_plateRadius),
                    ),
                    child: SizedBox.square(
                      dimension: _plate,
                      child: Icon(
                        AlgIcons.pictureAsPdf,
                        size: AlgShapes.iconSm,
                        color: colors.error,
                      ),
                    ),
                  ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          title,
                          style: AlgTypography.rowTitle.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: _lineGap),
                        Text(
                          subtitle,
                          style: AlgTypography.caption.copyWith(
                            color: isFailed
                                ? colors.error
                                : colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(width: _gap),
                    trailing,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
