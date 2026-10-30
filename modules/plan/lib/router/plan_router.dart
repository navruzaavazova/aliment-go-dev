import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/widgets.dart';

/// Выходы с S8.
abstract interface class PlanRouter {
  /// К делу S3 — со сменой стека: на S6 и S7 закончившегося хода
  /// не возвращаются.
  void openCase(BuildContext context);

  /// S8 в архиве (D72): «Назад» — на S10, откуда открыли.
  void back(BuildContext context);

  /// S8 в архиве: текущая S8 по ходу [turnId] — вместо архивной в стеке.
  void openCurrentPlan(BuildContext context, {required String turnId});

  /// S5 поверх S8 по делу (D58): «Ситуация изменилась» на S8 и S8-wait,
  /// «Это не так» у допущения ([disputedAssumption]), «Изменить ответ»
  /// на S8-stop. Поле — черновик или пустое: прошлого текста нет (D72).
  /// «Назад» с S5 — на эту S8.
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? disputedAssumption,
  });

  /// S9 — документ [templateId] плана поверх S8; шаг — для подзаголовка
  /// «Шаг N · {название}», `null` — документа нет ни в одном шаге.
  /// [deadline] — срок шага, [planCreatedAt] — день плана: отметка подачи
  /// и ПОДАНО на S9 (AG-0022).
  /// `true` — на S9 сохранили факты или собрали документ: план перечитать
  /// (D61).
  Future<bool> openDocument(
    BuildContext context, {
    required String templateId,
    int? stepNumber,
    String? stepTitle,
    Deadline? deadline,
    DateTime? planCreatedAt,
  });

  /// «Мои подачи» поверх S8 (AG-0023); [caseTitle] — подзаголовок шапки,
  /// пока дело грузится. `true` — подачи меняли или на S9 что-то
  /// сохранили: план перечитать (D61).
  Future<bool> openSubmissions(
    BuildContext context, {
    required String caseTitle,
  });

  /// «Как найти юриста» (⏳ Q40).
  void findLawyer(BuildContext context);
}
