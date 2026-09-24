import 'package:flutter_test/flutter_test.dart';
import 'package:intake/data/service/intake_session_opened_listener.dart';

import '../../support/intake_mocks.dart';

void main() {
  test('вход — анкета уходит на сервер', () {
    final service = FakeIntakeSyncService();
    addTearDown(service.dispose);

    IntakeSessionOpenedListener(syncService: service).onSessionOpened();

    expect(service.syncCalls, 1);
  });
}
