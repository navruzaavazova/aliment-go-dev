import 'package:flutter/widgets.dart';
import 'package:submissions/domain/entities/exit_step.dart';
import 'package:submissions/domain/entities/submission_edit_request.dart';
import 'package:submissions/domain/entities/submissions_form_outcome.dart';

/// Выходы с «Мои подачи». Реализация — в модуле навигации.
abstract interface class MySubmissionsRouter {
  /// S9 документа-выхода [templateId] поверх экрана: [step] — документ
  /// в плане, S9 со шагом; `null` — S9 «из каталога» (AG-0023 SPEC §3.2).
  /// `true` — на S9 что-то сохранили: перечитать дело.
  Future<bool> openExit(
    BuildContext context, {
    required String caseId,
    required String templateId,
    ExitStep? step,
  });

  /// «Отметить подачу»: каталог S4.5a, затем форма S4.5b, которая сама
  /// пишет подачу в дело. `null` — ушли «назад».
  Future<SubmissionsFormOutcome?> addSubmission(
    BuildContext context, {
    required String caseId,
  });

  /// Форма S4.5b-edit по [request]. `null` — ушли «назад».
  Future<SubmissionsFormOutcome?> editSubmission(
    BuildContext context,
    SubmissionEditRequest request,
  );

  /// «Назад» — туда, откуда пришли; [changed] — открывшему перечитать план.
  void back(BuildContext context, {required bool changed});

  /// «К списку дел» — дела нет.
  void toCases(BuildContext context);
}
