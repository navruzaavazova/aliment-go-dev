import 'package:flutter/material.dart';
import 'package:ui_kit/feedback/step_progress.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// «Плана пока нет» на S3 черновика (`02 Дела`): сплошной `tintOf(primary)`
/// и `borderOf(primary)`, иконка `chat_bubble`, ниже — прогресс анкеты.
///
/// [progress] и [progressCaption] — только у дела с анкетой на этом
/// устройстве; без них карточка короче.
class CallToPlan extends StatelessWidget {
  const CallToPlan({
    required this.title,
    required this.text,
    this.progress,
    this.progressCaption,
    this.icon = AlgIcons.chatBubble,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 15,
    vertical: 14,
  );
  static const double _iconSize = 20;
  static const double _gap = 10;
  static const double _textGap = 4;
  static const double _progressGap = 12;
  static const double _captionGap = 8;

  final String title;
  final String text;
  final double? progress;
  final String? progressCaption;

  /// `chat_bubble`; у дела со `stop` фича ставит свою.
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final value = progress;
    final caption = progressCaption;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tintOf(colors.primary),
        borderRadius: BorderRadius.circular(AlgShapes.radiusCard),
        border: Border.all(color: colors.borderOf(colors.primary)),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(icon, size: _iconSize, color: colors.accentText),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        style: AlgTypography.rowStrong.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: _textGap),
                      Text(
                        text,
                        style: AlgTypography.row.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (value != null) ...<Widget>[
              const SizedBox(height: _progressGap),
              StepProgress(value: value),
            ],
            if (caption != null) ...<Widget>[
              const SizedBox(height: _captionGap),
              Text(
                caption,
                style: AlgTypography.caption.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
