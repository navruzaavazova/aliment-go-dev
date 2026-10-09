import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:reference/reference.dart';

/// Выбор документа для подачи из «Мои подачи» (AG-0023): форма поверх
/// выбора сама пишет подачу в дело [caseId]; её итог выбор отдаёт дальше
/// и закрывается сам, как у новой подачи из анкеты.
class CaseSubmissionDocumentPickerRouterImpl implements DocumentPickerRouter {
  const CaseSubmissionDocumentPickerRouterImpl({required this.caseId});

  final String caseId;

  @override
  Future<void> pick(BuildContext context, CatalogItem item) async {
    final router = context.router;
    final result = await router.push<SubmissionFormResult>(
      SubmissionFormRoute(
        args: SubmissionFormArgs.fromCase(item: item, caseId: caseId),
      ),
    );
    if (result == null) return;

    await router.maybePop<SubmissionFormResult>(result);
  }

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());
}
