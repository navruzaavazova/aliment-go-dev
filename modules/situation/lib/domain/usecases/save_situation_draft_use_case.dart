import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:situation/domain/entities/situation_hint.dart';
import 'package:situation/domain/repository_interfaces/situation_draft_repository.dart';

/// Ввод S5 — в черновик дела. Сбой записи экран не останавливает.
class SaveSituationDraftUseCase extends UseCase<void, SituationInput> {
  const SaveSituationDraftUseCase({required this._repository});

  final SituationDraftRepository _repository;

  @override
  Future<void> makeRequest(SituationInput params) => _repository.saveInput(
    params.draftKey,
    text: params.text,
    hints: params.hints,
  );
}

/// Что введено на S5 по делу [caseId]; `null` — дело из анкеты ещё
/// не создано (D51).
class SituationInput extends Equatable {
  const SituationInput({
    required this.caseId,
    required this.text,
    required this.hints,
  });

  final String? caseId;

  /// Ключ черновика: дело или служебный ключ дела из анкеты.
  String get draftKey => caseId ?? SituationDraftRepository.pendingKey;

  final String text;
  final Set<SituationHint> hints;

  @override
  List<Object?> get props => [caseId, text, hints];
}
