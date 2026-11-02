import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';

/// Какой диалог выхода показать (SPEC AG-0032 §4): шаг анкеты, которая
/// есть только на телефоне — дела на сервере у неё нет, после выхода её
/// не будет. `null` — такой анкеты нет. Черновики S5 и S7 у дел в счёт
/// не идут.
///
/// Черновик не прочитался — `null`: выход важнее предупреждения.
class PrepareLogoutUseCase
    extends UseCase<IntakeProgress?, EmptyUseCaseParams> {
  const PrepareLogoutUseCase({required this._drafts, required this._logger});

  final LocalIntakeDraftService _drafts;
  final Logger _logger;

  @override
  Future<IntakeProgress?> makeRequest(EmptyUseCaseParams params) async {
    try {
      final draft = await _drafts.status();

      return draft != null && draft.caseId == null ? draft.progress : null;
    } on Object catch (error, stackTrace) {
      _logger.error(error, stackTrace, message: 'Черновик анкеты не прочитан');

      return null;
    }
  }
}
