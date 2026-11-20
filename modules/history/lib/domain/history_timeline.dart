import 'package:case_data/case_data.dart';
import 'package:equatable/equatable.dart';

/// Лента S10 по дням (SPEC AG-0046 §1–2, D79): дни — новые сверху, внутри
/// дня — по времени, новые сверху. День — по местному времени устройства.
///
/// - Ходов разбора в ленте нет: они остаются в данных — на них опирается
///   [isDraft], — но в дни не попадают. День из одних ходов исчезает.
/// - Подачи дня — одно событие: сумма `count`, все каналы; `id` и `at` —
///   самой поздней подачи дня. Склейка — здесь, а не на бэкенде: день —
///   местный, как у капса дня.
abstract final class HistoryTimeline {
  static List<HistoryDay> days(List<CaseHistoryItem> items) {
    final sorted = [
      for (final item in items)
        if (item is! HistoryTurn) item,
    ]..sort((a, b) => b.at.compareTo(a.at));
    // Порядок вставки — порядок дней: события уже новые сверху.
    final byDay = <DateTime, List<CaseHistoryItem>>{};
    for (final item in sorted) {
      final local = item.at.toLocal();
      final dayItems = byDay.putIfAbsent(
        DateTime(local.year, local.month, local.day),
        () => [],
      );
      // Первая подача дня — самая поздняя: её место, `id` и `at`.
      final latest = item is HistorySubmission
          ? dayItems.whereType<HistorySubmission>().firstOrNull
          : null;
      if (item is HistorySubmission && latest != null) {
        dayItems[dayItems.indexOf(latest)] = _merge(latest, item);
      } else {
        dayItems.add(item);
      }
    }

    return List.unmodifiable([
      for (final MapEntry(key: date, value: dayItems) in byDay.entries)
        HistoryDay(date: date, items: List.unmodifiable(dayItems)),
    ]);
  }

  /// Догрузка: [page] — следующая страница после [loaded]. Событие с тем же
  /// `id` уже есть — остаётся одно, с более поздним `at`: склейка
  /// `document_prepared` на бэкенде поднимает `at`, и событие приходит
  /// повторно на другой странице (D80). Пропуск события, ушедшего наверх, —
  /// вопрос курсора бэкенду (⏳ Q69), здесь не чинится.
  static List<CaseHistoryItem> append(
    List<CaseHistoryItem> loaded,
    List<CaseHistoryItem> page,
  ) {
    final byId = <String, CaseHistoryItem>{
      for (final item in loaded) item.id: item,
    };
    for (final item in page) {
      final known = byId[item.id];
      if (known == null || item.at.isAfter(known.at)) byId[item.id] = item;
    }

    return List.unmodifiable(byId.values);
  }

  static HistorySubmission _merge(
    HistorySubmission latest,
    HistorySubmission other,
  ) => HistorySubmission(
    id: latest.id,
    at: latest.at,
    count: latest.count + other.count,
    channels: Set.unmodifiable({...latest.channels, ...other.channels}),
  );

  /// Текущая версия плана — открыта ли из S8 в архиве «Открыть» и «К
  /// текущему плану», ход для выходов «в плане» в «Моих подачах». `null` —
  /// плана нет или его событие ещё не загружено.
  static HistoryPlanVersion? currentPlan(List<CaseHistoryItem> items) {
    for (final item in items) {
      if (item is HistoryPlanVersion && item.isCurrent) return item;
    }

    return null;
  }

  /// Ходов разбора в деле не было — подпись черновика под лентой (SPEC
  /// AG-0046 §3). Ходы в ленте не видны, но здесь считаются: дело со `stop`
  /// без плана — не черновик. Пока не загружены все страницы — не известно.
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
