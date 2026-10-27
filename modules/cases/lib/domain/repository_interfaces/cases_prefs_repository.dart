/// Настройки S2 на устройстве (AG-0031).
abstract interface class CasesPrefsRepository {
  /// «Завершённые · N» свёрнуты; по умолчанию — да (SPEC §4).
  bool get isArchivedCollapsed;

  Future<void> setArchivedCollapsed({required bool isCollapsed});
}
