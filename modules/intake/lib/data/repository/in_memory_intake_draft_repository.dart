import 'package:case_data/case_data.dart';
import 'package:intake/domain/entities/intake_draft.dart';
import 'package:intake/domain/entities/intake_sync_state.dart';
import 'package:intake/domain/repository_interfaces/intake_draft_repository.dart';

/// Черновик анкеты готового дела — в памяти скоупа правки (D84).
///
/// На устройство не пишется: ПДн дела не ложатся на диск, стирать при выходе
/// из аккаунта и удалении дела нечего, а выход из правки — «на сервере
/// ничего не поменялось» сам собой. Отправки нет (`NoopIntakeSyncService`):
/// состояние отправки и отметки о ней не хранятся.
///
/// Пройденные шаги объединяются с сохранёнными, как у хранилища нового
/// дела, кроме записи с заменой набора — смены статуса и ответа о листе.
class InMemoryIntakeDraftRepository implements IntakeDraftRepository {
  IntakeDraft? _draft;

  @override
  Future<IntakeDraft?> read() async => _draft;

  /// Отправки у правки нет — снимка для неё тоже.
  @override
  Future<(IntakeDraft, IntakeSyncState)?> readForSync({
    bool strict = false,
  }) async => null;

  @override
  Future<void> save(
    IntakeDraft draft, {
    bool replaceCompletedSteps = false,
  }) async {
    final stored = _draft;
    _draft = replaceCompletedSteps || stored == null
        ? draft
        : draft.copyWith(
            completedSteps: {
              ...stored.completedSteps,
              ...draft.completedSteps,
            },
          );
  }

  /// Отправки у правки нет — отмечать нечего.
  @override
  Future<void> markCreateSent({required String idempotencyKey}) =>
      Future<void>.value();

  @override
  Future<void> markStartedAsGuest({required String idempotencyKey}) =>
      Future<void>.value();

  @override
  Future<void> markSent({
    required String idempotencyKey,
    required int revision,
    required CaseRef sentCase,
    bool applied = true,
  }) => Future<void>.value();

  @override
  Future<void> clear() async => _draft = null;
}
