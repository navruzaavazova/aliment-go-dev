import 'package:core_contracts/core_contracts.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Подача добавлена, изменена или удалена (S4.5b) — черновик с новым
/// списком подач в локальное хранилище.
///
/// Только запись: шаг подач (S4.5) пройденным не отмечается и отправка не запускается.
/// На сервер список уходит снимком по «К описанию ситуации»
/// (`SaveIntakeStepUseCase`, D45). Не записалось —
/// `IntakeDraftNotSavedFailure`, как у шага.
///
/// Указатель анкеты берётся из хранилища, а не из черновика экрана:
/// в черновике сессии он не двигается, и запись подачи откатила бы место,
/// где человек остановился.
class SaveSubmissionsUseCase extends UseCase<void, IntakeDraft> {
  const SaveSubmissionsUseCase({required this._draftRepository});

  final IntakeDraftRepository _draftRepository;

  @override
  Future<void> makeRequest(IntakeDraft params) async {
    final pointer = (await _draftRepository.read())?.step ?? params.step;

    await _draftRepository.save(params.copyWith(step: pointer));
  }
}
