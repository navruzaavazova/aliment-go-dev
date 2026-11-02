import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Лента S10 по дням (SPEC AG-0033 §2): дни — новые сверху, внутри дня —
/// по времени, новые сверху. День — по местному времени устройства.
abstract final class HistoryTimeline {
  static List<HistoryDay> days(List<CaseHistoryItem> items) {
    final sorted = [...items]..sort((a, b) => b.at.compareTo(a.at));
    // Порядок вставки — порядок дней: события уже новые сверху.
    final byDay = <DateTime, List<CaseHistoryItem>>{};
    for (final item in sorted) {
      final local = item.at.toLocal();
      byDay
          .putIfAbsent(DateTime(local.year, local.month, local.day), () => [])
          .add(item);
    }

    return List.unmodifiable([
      for (final MapEntry(key: date, value: dayItems) in byDay.entries)
        HistoryDay(date: date, items: List.unmodifiable(dayItems)),
    ]);
  }

  /// Текущая версия плана — для баннера S8 в архиве («сейчас действует
  /// версия M») и «К текущему плану». `null` — плана нет или его событие
  /// ещё не загружено.
  static HistoryPlanVersion? currentPlan(List<CaseHistoryItem> items) {
    for (final item in items) {
      if (item is HistoryPlanVersion && item.isCurrent) return item;
    }

    return null;
  }

  /// Ходов разбора в деле не было — подпись черновика под лентой (SPEC §4).
  /// Пока не загружены все страницы — не известно.
  static bool isDraft(List<CaseHistoryItem> items, {required bool hasMore}) =>
      !hasMore && !items.any((item) => item is HistoryTurn);
}

/// День ленты.
class HistoryDay extends Equatable {
  const HistoryDay({required this.date, required this.items});

  /// Полночь местного дня.
  final DateTime date;

  final List<CaseHistoryItem> items;

  @override
  List<Object?> get props => [date, items];
}
