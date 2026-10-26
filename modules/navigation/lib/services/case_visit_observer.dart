import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:case_data/case_data.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/routes/app_router.dart';

/// Отметка «последнее открытое» (D68): S3, S8 и S9 дела показались — дело
/// открыто, и пометка «перенесено из гостя» снята (D69). Одна точка вместо
/// правок в `plan` и `documents`; роуты без `caseId` и прочие экраны
/// не трогает.
class CaseVisitObserver extends AutoRouterObserver {
  CaseVisitObserver({required this.visits});

  final CaseVisitService visits;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _mark(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) _mark(newRoute);
  }

  void _mark(Route<dynamic> route) {
    final caseId = caseIdOf(route.data?.args);
    if (caseId != null) opened(caseId);
  }

  /// Дело [caseId] открыто.
  @visibleForTesting
  void opened(String caseId) {
    unawaited(visits.markOpened(caseId));
    unawaited(visits.clearTransferred(caseId));
  }

  /// Дело экрана, который считается «открыть дело»; иначе `null`.
  static String? caseIdOf(Object? args) => switch (args) {
    CaseHubRouteArgs(:final caseId) ||
    PlanRouteArgs(:final caseId) ||
    DocumentRouteArgs(:final caseId) => caseId,
    _ => null,
  };
}
