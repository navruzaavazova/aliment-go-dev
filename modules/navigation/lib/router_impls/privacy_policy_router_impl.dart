import 'dart:async';

import 'package:auth/auth.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';

/// Переходы с политики (D71): экран лежит поверх S0, S1.2 или S11 — «назад»
/// снимает его, отметки под ним целы.
class PrivacyPolicyRouterImpl implements PrivacyPolicyRouter {
  const PrivacyPolicyRouterImpl();

  @override
  void back(BuildContext context) => unawaited(context.router.maybePop());
}
