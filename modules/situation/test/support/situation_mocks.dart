import 'package:mocktail/mocktail.dart';
import 'package:situation/domain/usecases/read_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/save_situation_draft_use_case.dart';
import 'package:situation/domain/usecases/submit_situation_use_case.dart';

class MockReadSituationDraftUseCase extends Mock
    implements ReadSituationDraftUseCase {}

class MockSaveSituationDraftUseCase extends Mock
    implements SaveSituationDraftUseCase {}

class MockSubmitSituationUseCase extends Mock
    implements SubmitSituationUseCase {}

/// Use case'ы S5 — один набор на тест.
class SituationMocks {
  final MockReadSituationDraftUseCase readDraft =
      MockReadSituationDraftUseCase();
  final MockSaveSituationDraftUseCase saveDraft =
      MockSaveSituationDraftUseCase();
  final MockSubmitSituationUseCase submit = MockSubmitSituationUseCase();
}
