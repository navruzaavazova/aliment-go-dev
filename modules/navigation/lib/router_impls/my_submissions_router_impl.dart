import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:submissions/submissions.dart';

/// Выходы с «Мои подачи» (AG-0023).
///
/// - Выход «в плане» — S9 со шагом, иначе S9 «из каталога»; оба поверх
///   экрана, назад с флагом изменений.
/// - «Отметить подачу» — каталог S4.5a для дела, форма поверх него сама
///   пишет подачу; правка — форма S4.5b-edit. Итог формы — в тип
///   `submissions`: типов `intake` в модуле экрана нет.
/// - «Назад» — `pop` с флагом изменений: у экрана `PopScope(canPop: false)`.
class MySubmissionsRouterImpl implements MySubmissionsRouter {
  const MySubmissionsRouterImpl({required this.caseId, this.turnId});

  final String caseId;
  final String? turnId;

  @override
  Future<bool> openExit(
    BuildContext context, {
    required String caseId,
    required String templateId,
    ExitStep? step,
  }) async =>
      await context.router.push<bool>(
        step == null
            ? DocumentRoute(
                caseId: caseId,
                templateId: templateId,
                turnId: turnId,
                entry: DocumentEntry.catalog,
              )
            : DocumentRoute(
                caseId: caseId,
                templateId: templateId,
                stepNumber: step.number,
                stepTitle: step.title,
                deadline: step.deadline,
                planCreatedAt: step.planCreatedAt,
                turnId: turnId,
                entry: DocumentEntry.submissions,
              ),
      ) ??
      false;

  @override
  Future<SubmissionsFormOutcome?> addSubmission(
    BuildContext context, {
    required String caseId,
  }) async => outcomeOf(
    await context.router.push<SubmissionFormResult>(
      SubmissionDocumentPickerRoute(caseId: caseId),
    ),
  );

  @override
  Future<SubmissionsFormOutcome?> editSubmission(
    BuildContext context,
    SubmissionEditRequest request,
  ) async => outcomeOf(
    await context.router.push<SubmissionFormResult>(
      SubmissionFormRoute(
        args: SubmissionFormArgs.editInCase(
          caseId: request.caseId,
          submission: request.submission,
          item: request.document,
          track: request.track,
          focus: switch (request.focus) {
            SubmissionEditFocus.none => SubmissionFormFocus.none,
            SubmissionEditFocus.response => SubmissionFormFocus.response,
            SubmissionEditFocus.deliveredAt => SubmissionFormFocus.deliveredAt,
          },
        ),
      ),
    ),
  );

  @override
  void back(BuildContext context, {required bool changed}) =>
      context.router.pop<bool>(changed);

  @override
  void toCases(BuildContext context) => unawaited(
    context.router.root.replaceAll(<PageRouteInfo>[const CasesRoute()]),
  );

  /// Итог формы S4.5b — в тип экрана.
  @visibleForTesting
  static SubmissionsFormOutcome? outcomeOf(SubmissionFormResult? result) =>
      switch (result) {
        SubmissionAdded(:final caseEntity) ||
        SubmissionUpdated(
          :final caseEntity,
        ) => SubmissionsCaseChanged(caseEntity),
        SubmissionRemoved(:final caseEntity) => SubmissionsSubmissionRemoved(
          caseEntity,
        ),
        SubmissionGone() => const SubmissionsSubmissionGone(),
        SubmissionCaseGone() => const SubmissionsCaseGone(),
        SubmissionCaseArchived() => const SubmissionsCaseArchived(),
        // Из «Мои подачи» форма анкетных итогов не отдаёт; «назад» — `null`.
        SubmissionSaved() || SubmissionDeleted() || null => null,
      };
}
