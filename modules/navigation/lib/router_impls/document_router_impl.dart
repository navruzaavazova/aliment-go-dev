import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:reference/reference.dart';

/// Выходы с S9: назад на S8 с флагом изменений — по нему S8 перечитывает
/// план (D61); отметка подачи — форма S4.5b из плана поверх S9 (AG-0022).
class DocumentRouterImpl implements DocumentRouter {
  const DocumentRouterImpl();

  /// Итог формы — в тип S9: типы `intake` в `documents` не попадают.
  @override
  Future<MarkSubmissionOutcome?> markSubmission(
    BuildContext context, {
    required DocumentTarget target,
    required CatalogItem item,
  }) async {
    final result = await context.router.push<SubmissionFormResult>(
      SubmissionFormRoute(
        args: SubmissionFormArgs.fromPlan(
          item: item,
          plan: SubmissionPlanContext(
            caseId: target.caseId,
            stepNumber: target.stepNumber,
            stepTitle: target.stepTitle,
            deadline: target.deadline,
            planCreatedAt: target.planCreatedAt,
          ),
        ),
      ),
    );

    return outcomeOf(result);
  }

  /// Итог формы S4.5b — в тип S9.
  @visibleForTesting
  static MarkSubmissionOutcome? outcomeOf(SubmissionFormResult? result) =>
      switch (result) {
        SubmissionAdded(:final caseEntity, :final submission) =>
          SubmissionMarked(caseEntity, submission: submission),
        SubmissionCaseGone() => const SubmissionMarkCaseGone(),
        SubmissionCaseArchived() => const SubmissionMarkCaseArchived(),
        // Из плана форма отдаёт только эти два итога; «назад» — `null`.
        SubmissionSaved() ||
        SubmissionDeleted() ||
        SubmissionUpdated() ||
        SubmissionRemoved() ||
        SubmissionGone() ||
        null => null,
      };

  /// «Мои подачи» поверх S9-submitted (AG-0023); `true` — S9 перечитать.
  @override
  Future<bool> openSubmissions(
    BuildContext context, {
    required DocumentTarget target,
    required String caseTitle,
  }) async =>
      await context.router.push<bool>(
        MySubmissionsRoute(
          caseId: target.caseId,
          caseTitle: caseTitle,
          turnId: target.turnId,
        ),
      ) ??
      false;

  /// `pop`, а не `maybePop`: у S9 `PopScope(canPop: false)`, и `maybePop`
  /// снова спросил бы экран — «назад» по кругу. Решение о выходе уже
  /// принял блок (во время сборки он «назад» не пускает).
  @override
  void back(BuildContext context, {required bool changed}) =>
      context.router.pop<bool>(changed);
}
