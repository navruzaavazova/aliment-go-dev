import 'package:turn/domain/entities/answer_choice.dart';
import 'package:turn/domain/entities/answers_draft.dart';

/// Черновик S7 на устройстве — один, последнего хода с вопросами: живёт
/// до конца хода. Запись по другому ходу затирает прошлый черновик.
///
/// Черновик — удобство: не прочитался — «черновика нет», не записался —
/// запись в лог, экран работает дальше.
abstract interface class AnswersDraftRepository {
  /// Черновик хода [turnId]; нет или он другого хода — `null`.
  Future<AnswersDraft?> read(String turnId);

  /// Записать выбор, не трогая то, что помнит отправка.
  Future<void> saveChoices(String turnId, Map<String, AnswerChoice> choices);

  /// Отправка сейчас уйдёт — запомнить выбор и ключ до запроса: так повтор
  /// узнаётся и после убитого приложения.
  Future<void> markSending(AnswersDraft draft);

  /// Отправка ничего не создала (`409 turn_in_progress`) — забыть ключ,
  /// выбор оставить.
  Future<void> forgetSending(String turnId);

  /// Ход с ответами принят — черновик хода [turnId] больше не нужен.
  Future<void> remove(String turnId);

  /// Черновик любого хода — конец сессии.
  Future<void> clear();
}
