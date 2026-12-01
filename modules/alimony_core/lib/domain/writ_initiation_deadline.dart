import 'package:alimony_core/domain/working_day_calendar.dart';
import 'package:alimony_core/models/facts.dart';

/// Срок возбуждения производства по направленному листу — эталон расчёта
/// `writ_initiation_due_at` и `writ_initiation_expired` компактных фактов
/// (architecture §7.3, AG-0034, D73).
///
/// Дни считает код, а не модель (D13): по признаку «срок истёк» модель
/// выбирает между ожиданием и жалобой. Приложение функцию не вызывает —
/// compact собирает бэкенд; совпадение расчётов держат эталонные векторы
/// `contract/vectors/deadlines.json` (D87, D88).
abstract final class WritInitiationDeadline {
  /// Правило клиента: пристав возбуждает производство в течение 6 рабочих
  /// дней с получения листа (вкладка «Не возбуждено» документа 30.10.2026).
  static const int workingDays = 6;

  /// Срок и признак «истёк» — сегодня позже срока; в день срока ещё не истёк.
  ///
  /// `null` — лист не направляли, даты получения нет или срок выходит
  /// за покрытые календарём годы.
  static ({DateTime dueAt, bool isExpired})? of(
    Facts facts,
    WorkingDayCalendar calendar, {
    required DateTime today,
  }) {
    final enforcement = facts.enforcement;
    final receivedAt = enforcement?.writReceivedAt;
    if (enforcement?.writSent != true || receivedAt == null) return null;

    final dueAt = calendar.addWorkingDays(receivedAt, workingDays);
    if (dueAt == null) return null;

    final day = DateTime(today.year, today.month, today.day);

    return (dueAt: dueAt, isExpired: day.isAfter(dueAt));
  }
}
