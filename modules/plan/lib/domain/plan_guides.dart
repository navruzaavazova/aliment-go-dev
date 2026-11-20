import 'package:alimony_core/alimony_core.dart';

/// Справочные файлы клиента по ссылкам шага (AG-0047, D83): не сайт,
/// а строка PDF `GuideFileRow` в шаге. Id файла — для
/// `GET /api/v1/guides/{guide_id}`.
abstract final class PlanGuides {
  /// Инструкция по административному иску (правило 4, К-6).
  static const String adminClaim = 'admin_claim';

  /// Id файла по ссылке шага; `null` — ссылка не файл, а сайт.
  static String? idOf(StepLink link) => switch (link) {
    StepLink.adminClaimGuide => adminClaim,
    _ => null,
  };
}
