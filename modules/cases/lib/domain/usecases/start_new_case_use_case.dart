import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';

/// «Новое дело» на S2 (D68): подготовить анкету — продолжить незаконченную,
/// дослать и стереть законченную. Исход — что открыть.
class StartNewCaseUseCase
    extends UseCase<StartNewCaseResult, EmptyUseCaseParams> {
  const StartNewCaseUseCase({required this._draftService});

  final LocalIntakeDraftService _draftService;

  @override
  Future<StartNewCaseResult> makeRequest(EmptyUseCaseParams params) =>
      _draftService.startNew();
}
