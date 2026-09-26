import 'package:flutter/material.dart';
import 'package:ui_kit/cards/glass_panel.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Карточка шага плана (design.md §5.2, S8): номер в круге 28, заголовок
/// `rowStrong`, подпись `caption`, под ней — бейдж срока и строки документов
/// под волосяной линией.
///
/// Шаг всегда раскрыт: сворачивания тела в макете нет (AG-0015). Номер
/// нейтральный ([isMuted]) — у шагов «потом».
class StepCard extends StatelessWidget {
  const StepCard({
    required this.number,
    required this.title,
    this.caption,
    this.badge,
    this.documents = const <Widget>[],
    this.isMuted = false,
    super.key,
  });

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(14, 12, 14, 14);
  static const double _numberSize = 28;
  static const double _numberGap = 12;
  static const double _captionGap = 3;
  static const EdgeInsets _badgePadding = EdgeInsets.only(top: 11, bottom: 2);
  static const double _documentsGap = 12;

  final int number;
  final String title;

  /// Тело шага: что и как делать.
  final String? caption;

  /// Срок под текстом — `WaitBadge` «Ответ до …».
  final Widget? badge;

  /// Строки документов шага — `DocRow`; линии между ними рисует карточка.
  final List<Widget> documents;

  /// Номер на нейтральной заливке вместо тинта акцента.
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final body = caption;
    final dateBadge = badge;

    return GlassPanel(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ExcludeSemantics(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isMuted
                        ? colors.neutralTintFill
                        : colors.tintOf(colors.primary),
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: _numberSize,
                    child: Center(
                      child: Text(
                        '$number',
                        style: AlgTypography.avatarInitialsSm.copyWith(
                          color: isMuted
                              ? colors.onSurfaceVariant
                              : colors.accentText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: _numberGap),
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
                    if (body != null) ...<Widget>[
                      const SizedBox(height: _captionGap),
                      Text(
                        body,
                        style: AlgTypography.caption.copyWith(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (dateBadge != null)
            Padding(padding: _badgePadding, child: dateBadge),
          if (documents.isNotEmpty) ...<Widget>[
            const SizedBox(height: _documentsGap),
            _Hairline(color: colors.outlineVariant),
            for (var index = 0; index < documents.length; index++) ...<Widget>[
              if (index > 0) _Hairline(color: colors.outlineVariant),
              documents[index],
            ],
          ],
        ],
      ),
    );
  }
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
