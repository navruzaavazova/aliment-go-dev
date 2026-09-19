import 'package:flutter/material.dart';
import 'package:ui_kit/ui_kit.dart';

/// Название экрана первым блоком скролла (design.md §3): `h1` и пояснение
/// `secondary`, отступ сверху — `AlgLayout.titleGapTop`.
///
/// Пояснение — строкой ([subtitle]) или готовыми кусками ([subtitleSpans]):
/// на S1.3 адрес в пояснении выделен начертанием.
class AuthTitle extends StatelessWidget {
  const AuthTitle({
    required this.title,
    this.subtitle,
    this.subtitleSpans,
    super.key,
  }) : assert(
         (subtitle == null) != (subtitleSpans == null),
         'Пояснение — либо строкой, либо кусками',
       );

  static const double _subtitleGap = 4;

  final String title;
  final String? subtitle;
  final List<InlineSpan>? subtitleSpans;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final style = AlgTypography.secondary.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Padding(
      padding: const EdgeInsets.only(top: AlgLayout.titleGapTop),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Semantics(
            header: true,
            child: Text(
              title,
              style: AlgTypography.h1.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: _subtitleGap),
          Text.rich(
            TextSpan(style: style, text: subtitle, children: subtitleSpans),
          ),
        ],
      ),
    );
  }
}
