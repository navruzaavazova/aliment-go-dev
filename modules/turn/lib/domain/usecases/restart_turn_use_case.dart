import 'package:case_data/case_data.dart';
import 'package:common_base/services.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';

/// Новый ход с тем же вводом — «Повторить» на ошибке и второй шаг
/// «Повторить сейчас».
///
/// Ввод берётся с сервера (`Turn.input`): черновик S5 стёрт после `202`,
/// и другого источника текста у клиента нет.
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
    final input = params.input;

    // Ход с ответами на вопросы повторить нечем (AG-0014): экран в этом
    // случае не показывает «Повторить», сюда попасть нельзя.
    if (input is! MessageTurnInput) {
      throw StateError('Повтор хода с вводом ${input.runtimeType}');
    }

    try {
      return await _repository.createTurn(
        caseId: params.caseId,
        message: input.message,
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
