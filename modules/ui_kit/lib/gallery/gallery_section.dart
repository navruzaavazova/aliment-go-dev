import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_shapes.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Группа галереи — заголовок и образцы под ним. Одна секция = одна страница
/// кита, чтобы галерея и кит листались одинаково.
class GallerySection extends StatelessWidget {
  const GallerySection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 12),
        child: Text(
          title.toUpperCase(),
          style: AlgTypography.caps.copyWith(
            color: context.alg.onSurfaceMuted,
            letterSpacing: 1.3,
          ),
        ),
      ),
      ...children,
    ],
  );
}

/// Один образец: подпись — это значение enum'а или имя токена, по которому
/// его ищут в ките.
class GallerySpecimen extends StatelessWidget {
  const GallerySpecimen({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        child,
        const SizedBox(height: 6),
        Text(
          label,
          style: AlgTypography.caption.copyWith(
            color: context.alg.onSurfaceMuted,
          ),
        ),
      ],
    ),
  );
}

/// Плитка токена цвета: сам цвет, его имя и значение.
class GalleryColorTile extends StatelessWidget {
  const GalleryColorTile({required this.name, required this.color, super.key});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 150,
    child: Row(
      children: <Widget>[
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.alg.outlineVariant),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name,
                style: AlgTypography.hint.copyWith(
                  color: context.alg.onSurface,
                ),
              ),
              Text(
                _hexOf(color),
                style: AlgTypography.caption.copyWith(
                  color: context.alg.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  /// `#RRGGBB` для непрозрачных цветов и `#AARRGGBB` для полупрозрачных:
  /// у кита есть и те, и другие, и разница видна только в записи.
  static String _hexOf(Color color) {
    final value = color.toARGB32();
    final hex = value.toRadixString(16).toUpperCase().padLeft(8, '0');

    return value >= 0xFF000000 ? '#${hex.substring(2)}' : '#$hex';
  }
}

/// Разделитель между блоками внутри секции — заголовок группы токенов.
class GalleryGroupLabel extends StatelessWidget {
  const GalleryGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 10),
    child: Text(
      text,
      style: AlgTypography.chip.copyWith(color: context.alg.onSurfaceVariant),
    ),
  );
}

/// Общий отступ содержимого галереи — тот же, что у экранов кита.
const EdgeInsets galleryPadding = EdgeInsets.symmetric(
  horizontal: AlgShapes.screenPadding,
);
