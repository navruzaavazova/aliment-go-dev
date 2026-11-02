import 'package:alimony_core/alimony_core.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';

/// Переходы анкеты. Шаги анкета меняет сама, внутри одного экрана (D55);
/// наружу — ситуация, выход, выбор региона шага 4, выбор документа и форма
/// подачи шага S4.5.
/// Реализация — в модуле навигации.
abstract interface class IntakeFlowRouter {
  /// Анкета пройдена: ситуация (S5) поверх анкеты — «назад» с неё вернёт
  /// на последний шаг. Дело из анкеты S5 найдёт или создаст сама (D51).
  /// [status] — статус производства черновика: по нему S5 выбирает чипсы
  /// (D73).
  void openSituation(
    BuildContext context, {
    required EnforcementStatus? status,
  });

  /// «Назад» с S4.1 — закрыть анкету молча, черновик уже сохранён
  /// (SPEC §7.5).
  void close(BuildContext context);

  /// Диалог «Дело удалено» (`IntakeDialogs.showCaseGone`). Завершается,
  /// когда диалог закрыт.
  Future<void> showCaseGone(BuildContext context);

  /// Выйти из анкеты на список дел — после «Дело удалено».
  void leaveToCases(BuildContext context);

  /// «Добавить подачу» на S4.5: выбор документа, поверх него — форма.
  /// `null` — ушли «назад», ничего не сохранено.
  Future<SubmissionFormResult?> addSubmission(BuildContext context);

  /// Строка подачи на S4.5 — форма в режиме правки.
  Future<SubmissionFormResult?> editSubmission(
    BuildContext context,
    SubmissionFormArgs args,
  );

  /// Смена статуса на шаге 1 заполненной анкеты — диалог
  /// (`IntakeDialogs.confirmStatusChange`). `true` — подтвердили.
  Future<bool> confirmStatusChange(BuildContext context);

  /// Поле «Регион» на S4.4: выбор субъекта РФ поверх анкеты, [currentCode]
  /// отмечен. Код выбранного; `null` — ушли «назад», выбор не менялся.
  Future<String?> pickRegion(BuildContext context, {String? currentCode});
}
