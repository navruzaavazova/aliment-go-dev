import 'dart:async';

import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Цитата с «Скопировать» в шите инструкции (SPEC AG-0047 §3): текст
/// обращения, который человек вставит на сайте.
///
/// Копирует экран — [onCopy]: что уходит в буфер (без кавычек-ёлочек)
/// и тост «Текст скопирован» — не дело кита. Кнопка после нажатия на
/// [copiedDuration] показывает [copiedLabel] с галочкой цвета success,
/// затем снова [copyLabel].
class CopyQuote extends StatefulWidget {
  const CopyQuote({
    required this.text,
    required this.copyLabel,
    required this.copiedLabel,
    required this.onCopy,
    this.isCopied = false,
    super.key,
  });

  /// Сколько держится «Скопировано».
  static const Duration copiedDuration = Duration(seconds: 2);

  /// Текст цитаты, как его видит человек.
  final String text;
  final String copyLabel;
  final String copiedLabel;
  final VoidCallback onCopy;

  /// Начальное состояние «Скопировано» — галерея и снимки.
  final bool isCopied;

  @override
  State<CopyQuote> createState() => _CopyQuoteState();
}

class _CopyQuoteState extends State<CopyQuote> {
  static const EdgeInsets _padding = EdgeInsets.only(
    left: 14,
    top: 12,
    right: 14,
  );
  static const double _radius = 14;
  static const double _iconSize = 18;
  static const double _gap = 6;

  late bool _isCopied = widget.isCopied;
  Timer? _timer;

  void _copy() {
    widget.onCopy();
    _timer?.cancel();
    setState(() => _isCopied = true);
    _timer = Timer(CopyQuote.copiedDuration, () {
      if (mounted) setState(() => _isCopied = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final foreground = _isCopied ? colors.success : colors.accentText;
    final label = _isCopied ? widget.copiedLabel : widget.copyLabel;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              widget.text,
              style: AlgTypography.row.copyWith(color: colors.onSurface),
            ),
            Semantics(
              button: true,
              liveRegion: true,
              label: label,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: _copy,
                behavior: HitTestBehavior.opaque,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AlgShapes.minTouch,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        _isCopied ? AlgIcons.check : AlgIcons.contentCopy,
                        size: _iconSize,
                        color: foreground,
                      ),
                      const SizedBox(width: _gap),
                      Text(
                        label,
                        style: AlgTypography.chip.copyWith(color: foreground),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
