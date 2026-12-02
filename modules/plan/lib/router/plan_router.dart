import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/widgets.dart';
import 'package:reference/reference.dart';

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
  /// «Назад» с S5 — на эту S8. [enforcementStatus] — по нему S5 выбирает
  /// чипсы (D73).
  void editSituation(
    BuildContext context, {
    required String caseTitle,
    String? disputedAssumption,
    EnforcementStatus? enforcementStatus,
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

  /// «Пришёл ответ» у шага-ветки (D73): правка подачи [submission] документа
  /// [item] в S4.5b поверх S8 — ответ пристава. `true` — сохранили или
  /// удалили: план перечитать, отписка делает его устаревшим (D63).
  Future<bool> editSubmission(
    BuildContext context, {
    required Submission submission,
    required CatalogItem item,
  });

  /// «Изменить статус на «Не возбуждено»» (D84) — диалог смены статуса
  /// D73. `true` — «Сменить».
  Future<bool> confirmStatusChange(BuildContext context);

  /// Анкета готового дела поверх S8 (D84): шаг 1 со статусом [status],
  /// данные — из дела; в конце — один патч и S5 по делу [caseTitle].
  /// Завершается, когда анкета закрыта: план перечитать — патч мог уйти.
  Future<void> openCaseIntake(
    BuildContext context, {
    required String caseTitle,
    required EnforcementStatus status,
  });

  /// «Мои подачи» поверх S8 (AG-0023); [caseTitle] — подзаголовок шапки,
  /// пока дело грузится. `true` — подачи меняли или на S9 что-то
  /// сохранили: план перечитать (D61).
  Future<bool> openSubmissions(
    BuildContext context, {
    required String caseTitle,
  });

  /// S7 вопросов спецблока [blockId] поверх S8 (D74): строка «Что ещё
  /// можно сделать» или «Перейти к блоку». [isRestart] — «Пройти заново».
  /// [ask] — кнопка шага-отметки (D89): вопросы `on_demand` с зависимыми.
  /// «Назад» с S7 — на эту S8; ход с S7 сам схлопывает стек.
  void openBlock(
    BuildContext context, {
    required String blockId,
    bool isRestart = false,
    List<String> ask = const [],
  });

  /// Ответ по шагу блока [blockId] появился или изменился (AG-0039, П8):
  /// S7 блока поверх S8 сразу шлёт ход `{block_id, answers: []}`; вопросы
  /// по ответу — обычным раундом S7, если модель их задаст. [replyKey] —
  /// отпечаток ответа: тот же ответ — тот же ключ идемпотентности.
  /// «Назад» с S7 — на эту S8.
  void updateBlock(
    BuildContext context, {
    required String blockId,
    required String replyKey,
  });
}
