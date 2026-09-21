import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Повторная отправка черновика: на входе в анкету и на выходе из неё —
/// зовут экраны анкеты (AG-0010). На старте приложения повтора нет:
/// сервис отправки живёт в скоупе анкеты (D45).
///
/// Отправлять нечего — сервис ответит сам ([SyncDeferred] или [SyncSynced]).
class SyncIntakeDraftUseCase extends UseCase<SyncOutcome, EmptyUseCaseParams> {
  const SyncIntakeDraftUseCase({required this._syncService});

  final IntakeSyncService _syncService;

  @override
  Future<SyncOutcome> makeRequest(EmptyUseCaseParams params) =>
      _syncService.sync();
}
