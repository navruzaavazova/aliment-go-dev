import 'package:flutter/widgets.dart';

/// Выходы с S10 (SPEC AG-0033 §2). Реализация — в модуле навигации.
/// Все — поверх S10: «назад» возвращает в журнал.
abstract interface class CaseHistoryRouter {
  /// S8 в архиве — прежняя версия [version] плана; [currentVersion]
  /// и [currentTurnId] — для баннера и «К текущему плану», `null` — текущей
  /// версии в журнале нет.
  void openPlanVersion(
    BuildContext context, {
    required int version,
    int? currentVersion,
    String? currentTurnId,
  });

  /// Текущая S8 по ходу [turnId] — пилюля ТЕКУЩАЯ.
  void openCurrentPlan(BuildContext context, {required String turnId});

  /// «Мои подачи» — подача и ответ пристава. [turnId] — ход текущей версии
  /// плана: выходы «в плане»; `null` — плана нет, выходы «из каталога».
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  });

  void back(BuildContext context);

  /// «К списку дел» — дела нет.
  void toCases(BuildContext context);
}
