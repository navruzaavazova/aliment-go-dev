import 'package:flutter/widgets.dart';

/// Выходы с S8.
abstract interface class PlanRouter {
  /// К делу S3 — со сменой стека: на S6 и S7 закончившегося хода
  /// не возвращаются.
  void openCase(BuildContext context);

  /// S5 поверх S8 по делу с прошлым текстом ситуации (D58): «Ситуация
  /// изменилась» на S8 и S8-wait, «Это не так» у допущения
  /// ([disputedAssumption]), «Изменить ответ» на S8-stop. «Назад» с S5 —
  /// на эту S8.
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? previousText,
    String? disputedAssumption,
  });

  /// S9 — документ [templateId] плана.
  void openDocument(BuildContext context, {required String templateId});

  /// «Как найти юриста» (⏳ Q40).
  void findLawyer(BuildContext context);
}
