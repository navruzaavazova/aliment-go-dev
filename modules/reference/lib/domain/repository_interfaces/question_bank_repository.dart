import 'package:reference/domain/entities/question_bank.dart';

/// Банк вопросов: `GET /api/v1/question-bank` с кэшем на устройстве.
///
/// Ошибки — `AppFailure` как пришли из сети (D42).
abstract interface class QuestionBankRepository {
  /// Банк из кэша; кэша нет — с сервера.
  ///
  /// [refresh] — мимо кэша, с сервера, с перезаписью кэша: в ответе хода
  /// встретился id, которого в кэше нет, — банк на сервере обновился.
  Future<QuestionBank> get({bool refresh = false});
}
