import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/routes/app_router.dart';
import 'package:reference/reference.dart';

/// Выбор документа для новой подачи: форма открывается поверх выбора —
/// «назад» с неё вернёт сюда (SPEC §2). Форма закончилась итогом — выбор
/// закрывается с ним же: каждый экран снимает только себя.
class NewSubmissionDocumentPickerRouterImpl implements DocumentPickerRouter {
  const NewSubmissionDocumentPickerRouterImpl();

  @override
  Future<void> pick(BuildContext context, CatalogItem item) async {
    final router = context.router;
    final result = await router.push<SubmissionFormResult>(
      SubmissionFormRoute(args: SubmissionFormArgs.create(item)),
    );
    if (result == null) return;

    await router.maybePop<SubmissionFormResult>(result);
  }

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());
}
