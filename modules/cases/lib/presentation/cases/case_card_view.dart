/// Строки карточки дела S2 (AG-0030 SPEC §2, §5).
class CaseCardView {
  const CaseCardView({
    required this.title,
    this.eyebrow,
    this.subtitle,
    this.counters = const <String>[],
    this.progress,
    this.metaStart,
    this.metaEnd,
    this.hasError = false,
  });

  final String title;
  final String? eyebrow;
  final String? subtitle;
  final List<String> counters;
  final double? progress;
  final String? metaStart;
  final String? metaEnd;

  /// Срок вышел: подпись `error` и граница `borderError`.
  final bool hasError;
}
