import 'package:case_data/domain/entities/case_removal.dart';

/// Удаление с отменой (AG-0031, SPEC §3): карточка пропадает сразу, запрос
/// уходит позже — когда закрылся тост «Отменить», приложение ушло в фон
/// или человек ушёл с S2. Одна очередь на процесс: удаление переживает
/// уход с экрана.
///
/// Пока удаление ждёт, список дел его не показывает ([pendingCaseIds],
/// [isDraftPending]) — иначе тихий перезапрос вернул бы карточку. Процесс
/// убит до отправки — удаления не было, дело вернётся в список.
abstract interface class CaseRemovalQueue {
  /// Дела, которые ждут удаления или удаляются сейчас.
  Set<String> get pendingCaseIds;

  /// Анкета без дела ждёт удаления.
  bool get isDraftPending;

  /// Удаление не удалось — карточка возвращается, S2 показывает тост
  /// «Повторить». Анкета не падает: она только на устройстве.
  Stream<CaseRemoval> get failures;

  void schedule(CaseRemoval removal);

  /// «Отменить» — `true`, если удаление ещё не ушло.
  bool undo(CaseRemoval removal);

  /// Отправить всё, что ждёт. Не бросает: сбои — в [failures].
  Future<void> flush();
}
