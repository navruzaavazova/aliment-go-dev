import 'dart:async';

import 'package:common_base/services.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Вошёл — анкета гостя уходит на сервер и становится делом аккаунта (D51).
///
/// Фоном: вход сеть не ждёт. Черновика нет — сервис вернёт «отправлять
/// нечего» без запроса. Попытка одна: не ушло — сам перенос не повторяется,
/// дело создаст следующая отправка — вход в анкету или выход из неё, шаг
/// анкеты, «Разобрать» на S5 (D51). До того черновик цел на устройстве.
class IntakeSessionOpenedListener implements SessionOpenedListener {
  const IntakeSessionOpenedListener({required this._syncService});

  final IntakeSyncService _syncService;

  @override
  void onSessionOpened() => unawaited(_syncService.sync());
}
