import 'package:flutter/widgets.dart';
import 'package:history/domain/entities/history_document_place.dart';

/// Выходы с S10 (SPEC AG-0033 §2, AG-0046). Реализация — в модуле навигации.
/// Все — поверх S10: «назад» возвращает в журнал.
abstract interface class CaseHistoryRouter {
  /// S8 в архиве — прежняя версия [version] плана; [currentTurnId] — для
  /// плашки с «Открыть» и «К текущему плану», `null` — текущей версии
  /// в журнале нет.
  void openPlanVersion(
    BuildContext context, {
    required int version,
    String? currentTurnId,
  });

  /// Текущая S8 по ходу [turnId] — текущая версия плана.
  void openCurrentPlan(BuildContext context, {required String turnId});

  /// «Мои подачи» — подачи дня и ответ пристава. [turnId] — ход текущей версии
  /// плана: выходы «в плане»; `null` — плана нет, выходы «из каталога».
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  });

  /// S9 документа [templateId] (AG-0046): по [place] — «в плане» со шагом
  /// или без, иначе «из каталога».
  void openDocument(
    BuildContext context, {
    required String templateId,
    required HistoryDocumentPlace place,
  });

  void back(BuildContext context);

  /// «К списку дел» — дела нет.
  void toCases(BuildContext context);
}
