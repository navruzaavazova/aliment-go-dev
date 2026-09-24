import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:mocktail/mocktail.dart';
import 'package:situation/domain/usecases/attach_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/read_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/submit_situation_use_case.dart';

class MockReadSituationDraftUseCase extends Mock
    implements ReadSituationDraftUseCase {}

class MockSaveSituationDraftUseCase extends Mock
    implements SaveSituationDraftUseCase {}

class MockAttachSituationDraftUseCase extends Mock
    implements AttachSituationDraftUseCase {}

class MockSubmitSituationUseCase extends Mock
    implements SubmitSituationUseCase {}

/// Дело из анкеты под управлением теста: [existing] — что отдаёт `current`,
/// [announce] — фоновое создание дела.
class FakePendingCaseService implements PendingCaseService {
  final StreamController<CaseRef> _created =
      StreamController<CaseRef>.broadcast();

  CaseRef? existing;
  PendingCaseResult result = const PendingCaseAbsent();

  @override
  Stream<CaseRef> get created => _created.stream;

  @override
  Future<CaseRef?> current() async => existing;

  @override
  Future<PendingCaseResult> ensureCreated() async => result;

  void announce(CaseRef caseRef) {
    existing = caseRef;
    _created.add(caseRef);
  }

  Future<void> dispose() => _created.close();
}

/// Use case'ы S5 — один набор на тест.
class SituationMocks {
  final MockReadSituationDraftUseCase readDraft =
      MockReadSituationDraftUseCase();
  final MockSaveSituationDraftUseCase saveDraft =
      MockSaveSituationDraftUseCase();
  final MockAttachSituationDraftUseCase attachDraft =
      MockAttachSituationDraftUseCase();
  final MockSubmitSituationUseCase submit = MockSubmitSituationUseCase();
  final FakePendingCaseService pendingCase = FakePendingCaseService();
}
