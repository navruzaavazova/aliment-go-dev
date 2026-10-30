import 'package:case_data/domain/entities/case_history_item.dart';
import 'package:equatable/equatable.dart';

/// Страница журнала дела — новые сверху.
class CaseHistoryPage extends Equatable {
  const CaseHistoryPage({required this.items, this.nextCursor});

  final List<CaseHistoryItem> items;

  /// Курсор следующей страницы; `null` — страниц больше нет.
  final String? nextCursor;

  bool get hasMore => nextCursor != null;

  @override
  List<Object?> get props => [items, nextCursor];
}
