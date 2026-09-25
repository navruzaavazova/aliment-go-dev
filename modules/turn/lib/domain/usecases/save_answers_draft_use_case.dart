import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/repository_interfaces/answers_draft_repository.dart';

/// Выбор на S7 — в черновик хода. Сбой записи экран не останавливает.
class SaveAnswersDraftUseCase extends UseCase<void, AnswersDraftInput> {
  const SaveAnswersDraftUseCase({required this._repository});

  final AnswersDraftRepository _repository;

  @override
  Future<void> makeRequest(AnswersDraftInput params) =>
      _repository.saveChoices(params.turnId, params.choices);
}

/// Выбор по вопросам хода [turnId].
class AnswersDraftInput extends Equatable {
  const AnswersDraftInput({required this.turnId, required this.choices});

  final String turnId;
  final Map<String, AnswerChoice> choices;

  @override
  List<Object?> get props => [turnId, choices];
}
