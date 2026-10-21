import 'dart:async';

import 'package:case_data/case_data.dart';

/// Дело из анкеты появилось на сервере — оно последнее открытое (SPEC
/// AG-0029 §1): так гостевое дело после входа встаёт первым в «Сейчас»
/// среди равных. Подписка — в composition root ([attach]), снимается при
/// сбросе DI ([detach]).
class CreatedCaseVisitMarker {
  CreatedCaseVisitMarker({required this.pendingCase, required this.visits});

  final PendingCaseService pendingCase;
  final CaseVisitService visits;

  StreamSubscription<CaseRef>? _subscription;

  void attach() => _subscription ??= pendingCase.created.listen(
    (ref) => unawaited(visits.markOpened(ref.id)),
  );

  Future<void> detach() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
