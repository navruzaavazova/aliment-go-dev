/// Канал связи с юристом клиента (К-7, Q40 ✅).
enum PlanLawyerChannel { telegram, max }

/// «Обратиться к юристу» (SPEC AG-0047 §5): рабочие контакты клиента,
/// а не данные пользователя. Экран показывает контакт строкой и просит
/// открыть чат, не зная ссылки.
abstract interface class PlanLawyerContacts {
  /// Контакт строкой для шита: «@pravogolik», «+7 913 733 23 63».
  String contactOf(PlanLawyerChannel channel);

  /// Открывает чат [channel]; `false` — не открылось (нет приложения
  /// и браузера, ссылка не принята): экран показывает тост.
  Future<bool> open(PlanLawyerChannel channel);
}
