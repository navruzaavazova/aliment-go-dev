import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:reference/reference.dart';

/// Переходы формы подачи S4.5b.
class SubmissionFormRouterImpl implements SubmissionFormRouter {
  const SubmissionFormRouterImpl();

  @override
  Future<CatalogItem?> changeDocument(
    BuildContext context, {
    required String currentId,
  }) => context.router.push<CatalogItem>(
    SubmissionDocumentPickerRoute(currentId: currentId),
  );

  @override
  Future<bool> confirmDelete(BuildContext context, {required String title}) =>
      IntakeDialogs.confirmSubmissionDelete(context, title: title);

  @override
  Future<bool> confirmCaseDelete(
    BuildContext context, {
    required String title,
    required DateTime submittedAt,
    required bool hasExitInPlan,
  }) => IntakeDialogs.confirmCaseSubmissionDelete(
    context,
    title: title,
    submittedAt: submittedAt,
    hasExitInPlan: hasExitInPlan,
  );

  @override
  void finish(BuildContext context, SubmissionFormResult result) =>
      unawaited(context.router.maybePop<SubmissionFormResult>(result));

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());
}
