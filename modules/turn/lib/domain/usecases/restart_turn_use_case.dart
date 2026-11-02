import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Новый ход с тем же вводом — «Повторить» на ошибке и второй шаг
/// «Повторить сейчас».
///
/// Ввод берётся с сервера (`Turn.input`): черновики S5 и S7 стёрты после
/// `202`, и другого источника ввода у клиента нет. [UnsupportedTurnInput]
/// и [ErasedMessageTurnInput] (текст стёрт, D72) сюда не доходят — их
/// отсекает экран.
///
/// Ключ идемпотентности новый на каждое нажатие: прошлый ход отменён или
/// упал, и повтор должен создать именно новый ход. Если ход у дела всё же
/// идёт (`409 turn_in_progress`) — возвращается его `turn_id`, S6 уходит
/// поллить его.
class RestartTurnUseCase extends UseCase<String, RestartTurnParams> {
  const RestartTurnUseCase({required this._repository, required this._uuid});

  final TurnRepository _repository;
  final UuidGenerator _uuid;

  @override
  Future<String> makeRequest(RestartTurnParams params) async {
    try {
      return await _repository.createTurn(
        caseId: params.caseId,
        input: params.input,
        idempotencyKey: _uuid.v4(),
      );
    } on TurnInProgressFailure catch (failure) {
      return failure.turnId;
    }
  }
}

/// Дело и ввод отменённого или упавшего хода.
class RestartTurnParams extends Equatable {
  const RestartTurnParams({required this.caseId, required this.input});

  final String caseId;
  final TurnInput input;

  @override
  List<Object?> get props => [caseId, input];
}
