import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Повторная отправка черновика: на входе в анкету, на выходе из неё
/// и на старте приложения.
///
/// Отправлять нечего (черновика нет или всё уже ушло) — [SyncDeferred]:
/// для вызывающего это «ничего не произошло».
class SyncIntakeDraftUseCase extends UseCase<SyncOutcome, EmptyUseCaseParams> {
  const SyncIntakeDraftUseCase({
    required this._draftRepository,
    required this._syncService,
  });

  final IntakeDraftRepository _draftRepository;
  final IntakeSyncService _syncService;

  @override
  Future<SyncOutcome> makeRequest(EmptyUseCaseParams params) async {
    final draft = await _draftRepository.read();

    if (draft == null || !draft.hasPendingChanges) return const SyncDeferred();

    return _syncService.sync(draft);
  }
}
