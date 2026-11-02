import 'package:flutter/widgets.dart';

/// Выходы с хаба дела S3 (D68). Реализация — в модуле навигации.
abstract interface class CaseHubRouter {
  /// План S8 хода [turnId]: «Открыть план», «Все документы», «Что делать
  /// дальше».
  void openPlan(
    BuildContext context, {
    required String caseId,
    required String turnId,
  });

  /// S5 дела: «Ситуация изменилась», «Описать ситуацию», «Обновить план».
  /// Поле — черновик или пустое: прошлого текста нет (D72). [showsHints]
  /// `false` — производства нет, S5 без чипс (D73).
  void openSituation(
    BuildContext context, {
    required String caseId,
    required String caseTitle,
    bool showsHints = true,
  });

  /// Ожидание S6 идущего хода [turnId] — «Смотреть разбор».
  void openTurn(
    BuildContext context, {
    required String caseId,
    required String turnId,
  });

  /// Анкета дела — «Заполнить» (D68).
  void openIntake(BuildContext context);

  /// «Мои подачи» дела — строка у завершённого дела (AG-0031). [turnId] —
  /// ход плана: выход на S9 «в плане».
  void openSubmissions(
    BuildContext context, {
    required String caseTitle,
    String? turnId,
  });

  /// S10 «Вся история» (AG-0033); [caseTitle] — подзаголовок шапки.
  void openHistory(BuildContext context, {required String caseTitle});

  /// «Назад» — на S2.
  void back(BuildContext context);

  /// «К списку дел» — дела нет.
  void toCases(BuildContext context);
}
