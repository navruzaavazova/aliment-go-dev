import 'dart:async';

import 'package:intake/domain/entities/sync_outcome.dart';
import 'package:intake/domain/services/clock.dart';
import 'package:intake/domain/services/intake_links.dart';
import 'package:intake/domain/services/intake_sync_service.dart';
import 'package:intake/domain/usecases/add_submission_use_case.dart';
import 'package:intake/domain/usecases/delete_submission_use_case.dart';
import 'package:intake/domain/usecases/load_case_edit_draft_use_case.dart';
import 'package:intake/domain/usecases/load_catalog_use_case.dart';
import 'package:intake/domain/usecases/load_document_catalog_use_case.dart';
import 'package:intake/domain/usecases/read_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/save_intake_status_use_case.dart';
import 'package:intake/domain/usecases/save_intake_step_use_case.dart';
import 'package:intake/domain/usecases/save_submissions_use_case.dart';
import 'package:intake/domain/usecases/submit_case_edit_use_case.dart';
import 'package:intake/domain/usecases/sync_intake_draft_use_case.dart';
import 'package:intake/domain/usecases/update_submission_use_case.dart';
import 'package:mocktail/mocktail.dart';

class MockReadIntakeDraftUseCase extends Mock
    implements ReadIntakeDraftUseCase {}

class MockSaveIntakeStepUseCase extends Mock implements SaveIntakeStepUseCase {}

class MockSaveIntakeStatusUseCase extends Mock
    implements SaveIntakeStatusUseCase {}

class MockSyncIntakeDraftUseCase extends Mock
    implements SyncIntakeDraftUseCase {}

class MockLoadCaseEditDraftUseCase extends Mock
    implements LoadCaseEditDraftUseCase {}

class MockSubmitCaseEditUseCase extends Mock
    implements SubmitCaseEditUseCase {}

class MockLoadCatalogUseCase extends Mock implements LoadCatalogUseCase {}

class MockLoadDocumentCatalogUseCase extends Mock
    implements LoadDocumentCatalogUseCase {}

class MockSaveSubmissionsUseCase extends Mock
    implements SaveSubmissionsUseCase {}

class MockAddSubmissionUseCase extends Mock implements AddSubmissionUseCase {}

class MockUpdateSubmissionUseCase extends Mock
    implements UpdateSubmissionUseCase {}

class MockDeleteSubmissionUseCase extends Mock
    implements DeleteSubmissionUseCase {}

class MockIntakeLinks extends Mock implements IntakeLinks {}

/// Сервис отправки с управляемым стримом исходов: тест сам шлёт
/// `SyncCaseGone` и прочее через [emit].
class FakeIntakeSyncService implements IntakeSyncService {
  final StreamController<SyncOutcome> _outcomes =
      StreamController<SyncOutcome>.broadcast();

  int syncCalls = 0;

  @override
  Stream<SyncOutcome> get outcomes => _outcomes.stream;

  @override
  Future<SyncOutcome> sync() async {
    syncCalls++;

    return const SyncDeferred();
  }

  void emit(SyncOutcome outcome) => _outcomes.add(outcome);

  @override
  void dispose() => unawaited(_outcomes.close());
}

/// Часы, стоящие на месте: «сегодня» в тестах анкеты — 20.09.2026.
class FixedClock implements Clock {
  FixedClock([DateTime? now]) : _now = now ?? DateTime(2026, 9, 20, 12);

  final DateTime _now;

  @override
  DateTime now() => _now;
}

/// Моки слоя domain для экранов анкеты — один набор на тест. Их же берёт
/// тестовый DI-модуль, чтобы блоки получали то, что застабил тест.
class IntakeMocks {
  final MockReadIntakeDraftUseCase readDraft = MockReadIntakeDraftUseCase();
  final MockSaveIntakeStepUseCase saveStep = MockSaveIntakeStepUseCase();
  final MockSaveIntakeStatusUseCase saveStatus = MockSaveIntakeStatusUseCase();
  final MockSyncIntakeDraftUseCase syncDraft = MockSyncIntakeDraftUseCase();
  final MockLoadCaseEditDraftUseCase loadCaseDraft =
      MockLoadCaseEditDraftUseCase();
  final MockSubmitCaseEditUseCase submitCaseEdit = MockSubmitCaseEditUseCase();
  final MockLoadCatalogUseCase loadCatalog = MockLoadCatalogUseCase();
  final MockLoadDocumentCatalogUseCase loadDocumentCatalog =
      MockLoadDocumentCatalogUseCase();
  final MockSaveSubmissionsUseCase saveSubmissions =
      MockSaveSubmissionsUseCase();
  final MockAddSubmissionUseCase addSubmission = MockAddSubmissionUseCase();
  final MockUpdateSubmissionUseCase updateSubmission =
      MockUpdateSubmissionUseCase();
  final MockDeleteSubmissionUseCase deleteSubmission =
      MockDeleteSubmissionUseCase();
  final FakeIntakeSyncService syncService = FakeIntakeSyncService();
  final FixedClock clock = FixedClock();
  final MockIntakeLinks links = MockIntakeLinks();
}
