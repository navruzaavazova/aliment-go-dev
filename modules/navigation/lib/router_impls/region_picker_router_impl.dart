import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';

/// Выбор региона S4.4 — вернуть код полю «Регион».
class RegionPickerRouterImpl implements RegionPickerRouter {
  const RegionPickerRouterImpl();

  @override
  void pick(BuildContext context, String code) =>
      unawaited(context.router.maybePop<String>(code));

  @override
  void close(BuildContext context) => unawaited(context.router.maybePop());
}
