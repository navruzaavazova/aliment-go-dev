import 'package:flutter/widgets.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

/// Переходы формы подачи S4.5b. Реализация — в модуле навигации.
abstract interface class SubmissionFormRouter {
  /// «Изменить» у документа — выбор документа поверх формы, текущий
  /// отмечен. `null` — вернулись «назад», документ прежний.
  Future<CatalogItem?> changeDocument(
    BuildContext context, {
    required String currentId,
  });

  /// Подтверждение «Удалить подачу?» из анкеты с названием документа
  /// [title]. `true` — удалить.
  Future<bool> confirmDelete(BuildContext context, {required String title});

  /// Подтверждение «Удалить подачу?» из «Мои подачи» (SPEC AG-0023 §6):
  /// документ [title] от [submittedAt]; [hasExitInPlan] — документ-выход
  /// подачи в плане, добавляется фраза про жалобу. `true` — удалить.
  Future<bool> confirmCaseDelete(
    BuildContext context, {
    required String title,
    required DateTime submittedAt,
    required bool hasExitInPlan,
  });

  /// Форма закончена — закрыть её с [result] тому, кто её открыл. Новую
  /// подачу из анкеты и «Мои подачи» выбор документа под формой отдаёт
  /// дальше и закрывается сам; отметку из плана получает S9, правку
  /// и удаление — «Мои подачи».
  void finish(BuildContext context, SubmissionFormResult result);

  /// «Назад» — без сохранения (SPEC §2) туда, откуда открыли: новая —
  /// в выбор документа, правка — в S4.5 или «Мои подачи», из плана — на S9.
  void close(BuildContext context);
}
