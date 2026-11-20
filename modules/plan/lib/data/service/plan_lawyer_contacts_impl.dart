import 'package:common_base/services.dart';
import 'package:plan/domain/services/plan_lawyer_contacts.dart';

/// Контакты юриста клиента (К-7, ответ 16.11) — внешним приложением через
/// `AppUrlLauncher`. Telegram без приложения открывается в браузере по t.me.
class PlanLawyerContactsImpl implements PlanLawyerContacts {
  const PlanLawyerContactsImpl({required this._launcher});

  final AppUrlLauncher _launcher;

  /// Telegram клиента.
  static const String telegramHandle = '@pravogolik';

  /// Номер в Max — как его дала клиент.
  static const String maxPhone = '+7 913 733 23 63';

  /// Чат Max по номеру. Публичной схемы ссылки по номеру у Max может
  /// не быть — проверить на устройстве (риск плана AG-0047); ссылка —
  /// одной константой, номер виден в шите строкой.
  static const String maxChatUrl = 'https://max.ru/+79137332363';

  @override
  String contactOf(PlanLawyerChannel channel) => switch (channel) {
    PlanLawyerChannel.telegram => telegramHandle,
    PlanLawyerChannel.max => maxPhone,
  };

  @override
  Future<bool> open(PlanLawyerChannel channel) => switch (channel) {
    PlanLawyerChannel.telegram => _launcher.telegram(telegramHandle),
    PlanLawyerChannel.max => _launcher.open(maxChatUrl),
  };
}
