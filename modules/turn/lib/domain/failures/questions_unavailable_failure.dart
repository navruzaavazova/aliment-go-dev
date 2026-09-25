import 'package:core_contracts/core_contracts.dart';

/// Ни одного вопроса раунда нет в банке — даже после его перезапроса.
/// Ответить нечего: S7 показывает ошибку с «Повторить» и «Вернуться к делу».
class QuestionsUnavailableFailure extends AppFailure {
  const QuestionsUnavailableFailure({
    super.message = 'No questions of the round in the bank',
  });

  @override
  List<Object?> get props => [message];
}
