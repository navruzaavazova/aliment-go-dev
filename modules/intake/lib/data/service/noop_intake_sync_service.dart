import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/intake_sync_service.dart';

/// Отправка анкеты готового дела — её нет (D84): шаги правки копятся
/// в памяти, на сервер уходит один патч в конце маршрута
/// (`SubmitCaseEditUseCase`). Подменяет корневой `IntakeSyncServiceImpl`
/// в скоупе правки: иначе правка ушла бы черновиком нового дела.
class NoopIntakeSyncService implements IntakeSyncService {
  const NoopIntakeSyncService();

  @override
  Future<SyncOutcome> sync() async => const SyncDeferred();

  @override
  Stream<SyncOutcome> get outcomes => const Stream<SyncOutcome>.empty();

  /// Стрима исходов нет — закрывать нечего.
  @override
  void dispose() {}
}
