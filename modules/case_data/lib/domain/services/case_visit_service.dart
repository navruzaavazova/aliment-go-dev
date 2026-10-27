import 'package:common_base/services.dart';

/// Когда человек последний раз открывал дело на этом устройстве (D68)
/// и какие дела перенесены из гостевого режима и ещё не открыты (D69).
///
/// Свойство устройства, а не дела: на сервер не уходит. Хранит только id
/// и время — ПДн нет. Стирается при выходе из сессии.
abstract interface class CaseVisitService implements CaseLocalData {
  /// Отметить, что дело [caseId] открыли сейчас. Сбой записи не бросает:
  /// отметка — удобство.
  Future<void> markOpened(String caseId);

  /// Отметки по id дела. Нет или не прочитались — пусто.
  Future<Map<String, DateTime>> lastOpened();

  /// Оставить отметки и пометки только дел [caseIds] — список с сервера:
  /// отметки удалённых дел не копятся. Сбой записи не бросает.
  Future<void> retainOnly(Set<String> caseIds);

  /// Дело [caseId] создано по анкете, начатой гостем, — на S2 у него
  /// «ПОСЛЕДНЕЕ ИЗМЕНЁННОЕ» до первого открытия (D69). Сбой записи
  /// не бросает: пометка — удобство.
  Future<void> markTransferred(String caseId);

  /// Перенесённые и ещё не открытые дела. Нет или не прочитались — пусто.
  Future<Set<String>> transferred();

  /// Дело [caseId] открыли — пометка снята. Сбой записи не бросает.
  Future<void> clearTransferred(String caseId);
}
