import 'package:flutter/material.dart';
import 'package:ui_kit/theme/alg_icons.dart';
import 'package:ui_kit/theme/alg_theme_context.dart';
import 'package:ui_kit/theme/alg_typography.dart';

/// Выбор пути «или» внутри `StepCard` (D74, макет AG-0035, П7): варианты
/// на нейтральной подложке, между ними разделитель [orLabel] капсом.
///
/// Тап по варианту раскрывает его пояснение и документы, повторный —
/// сворачивает; выбор не обязателен и нигде не сохраняется. Вариант без
/// пояснения и документов не нажимается.
class StepAlternatives extends StatefulWidget {
  const StepAlternatives({
    required this.options,
    required this.orLabel,
    super.key,
  });

  final List<StepAlternativeOption> options;

  /// «или» — капс поднимает виджет.
  final String orLabel;

  @override
  State<StepAlternatives> createState() => _StepAlternativesState();
}

class _StepAlternativesState extends State<StepAlternatives> {
  static const double _gap = 6;

  final Set<int> _expanded = <int>{};

  void _toggle(int index) => setState(() {
    if (!_expanded.remove(index)) _expanded.add(index);
  });

  @override
  Widget build(BuildContext context) {
    final options = widget.options;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        for (var index = 0; index < options.length; index++) ...<Widget>[
          if (index > 0) ...<Widget>[
            const SizedBox(height: _gap),
            _OrDivider(label: widget.orLabel),
            const SizedBox(height: _gap),
          ],
          _Option(
            option: options[index],
            isExpanded: _expanded.contains(index),
            onTap: options[index]._hasDetails ? () => _toggle(index) : null,
          ),
        ],
      ],
    );
  }
}

/// Вариант пути в [StepAlternatives].
class StepAlternativeOption {
  const StepAlternativeOption({
    required this.title,
    this.caption,
    this.documents = const <Widget>[],
  });

  /// Название пути — `rowTitle`.
  final String title;

  /// Пояснение — видно, когда вариант раскрыт.
  final String? caption;

  /// Строки документов пути — `DocRow`; видны, когда вариант раскрыт.
  final List<Widget> documents;

  bool get _hasDetails => caption != null || documents.isNotEmpty;
}

class _Option extends StatelessWidget {
  const _Option({
    required this.option,
    required this.isExpanded,
    required this.onTap,
  });

  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 11,
  );
  static const double _radius = 14;
  static const double _iconSize = 20;
  static const double _iconGap = 8;
  static const double _captionGap = 3;
  static const double _documentsGap = 8;

  final StepAlternativeOption option;
  final bool isExpanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final caption = option.caption;
    final tap = onTap;

    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Text(
            option.title,
            style: AlgTypography.rowTitle.copyWith(color: colors.onSurface),
          ),
        ),
        if (tap != null) ...<Widget>[
          const SizedBox(width: _iconGap),
          ExcludeSemantics(
            child: Icon(
              isExpanded ? AlgIcons.expandLess : AlgIcons.expandMore,
              size: _iconSize,
              color: colors.onSurfaceMuted,
            ),
          ),
        ],
      ],
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.neutralTintFill,
        borderRadius: BorderRadius.circular(_radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (tap == null)
              header
            else
              Semantics(
                button: true,
                expanded: isExpanded,
                child: GestureDetector(
                  onTap: tap,
                  behavior: HitTestBehavior.opaque,
                  child: header,
                ),
              ),
            if (isExpanded) ...<Widget>[
              if (caption != null) ...<Widget>[
                const SizedBox(height: _captionGap),
                Text(
                  caption,
                  style: AlgTypography.caption.copyWith(
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ],
              if (option.documents.isNotEmpty) ...<Widget>[
                const SizedBox(height: _documentsGap),
                for (
                  var index = 0;
                  index < option.documents.length;
                  index++
                ) ...<Widget>[
                  if (index > 0)
                    ColoredBox(
                      color: colors.outlineVariant,
                      child: const SizedBox(height: 1, width: double.infinity),
                    ),
                  option.documents[index],
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

/// «ИЛИ» между линиями `outline`.
class _OrDivider extends StatelessWidget {
  const _OrDivider({required this.label});

  static const double _gap = 10;

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.alg;
    final line = Expanded(
      child: ColoredBox(
        color: colors.outline,
        child: const SizedBox(height: 1),
      ),
    );

    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        children: <Widget>[
          line,
          const SizedBox(width: _gap),
          Text(
            label.toUpperCase(),
            style: AlgTypography.caps.copyWith(color: colors.onSurfaceMuted),
          ),
          const SizedBox(width: _gap),
          line,
        ],
      ),
    );
  }
}
