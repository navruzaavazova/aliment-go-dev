import 'dart:async';

import 'package:common_base/services.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Вошёл — анкета гостя уходит на сервер и становится делом аккаунта (D51).
///
/// Фоном: вход сеть не ждёт. Черновика нет — сервис вернёт «отправлять
/// нечего» без запроса; не ушло — повторят следующий шаг анкеты или
/// «Разобрать» на S5.
class IntakeSessionOpenedListener implements SessionOpenedListener {
  const IntakeSessionOpenedListener({required this._syncService});

  final IntakeSyncService _syncService;

  @override
  void onSessionOpened() => unawaited(_syncService.sync());
}
