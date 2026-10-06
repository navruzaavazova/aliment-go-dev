import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:reference/reference.dart';

/// Выбор документа из «Изменить» в форме — вернуть документ форме.
class ChangeDocumentPickerRouterImpl implements DocumentPickerRouter {
  const ChangeDocumentPickerRouterImpl();

  @override
  Future<void> pick(BuildContext context, CatalogItem item) =>
      context.router.maybePop<CatalogItem>(item);

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());
}
