import 'package:situation/domain/entities/situation_draft.dart';
import 'package:situation/domain/entities/situation_hint.dart';

/// Черновики S5 на устройстве — по делу: у каждого дела свой. Ключ —
/// `case_id`; у S5 после анкеты, пока дела нет (гость), — [pendingKey].
///
/// Черновик — удобство, а не данные дела: не прочитался — «черновика нет»,
/// не записался — запись в лог, экран работает дальше. Хранилище
/// не открылось — поверх не пишем: там черновики других дел. Записи идут по одной:
/// ввод, отправка и стирание не перетирают друг друга.
abstract interface class SituationDraftRepository {
  /// Черновик S5 по делу из анкеты, которое ещё не создано (D51).
  static const pendingKey = 'pending';

  Future<SituationDraft?> read(String caseId);

  /// Записать ввод, не трогая то, что помнит отправка (ключ идемпотентности).
  Future<void> saveInput(
    String caseId, {
    required String text,
    required Set<SituationHint> hints,
  });

  /// Отправка сейчас уйдёт — запомнить ввод, `message` и ключ до запроса:
  /// так повтор узнаётся и после убитого приложения.
  Future<void> markSending(String caseId, SituationDraft draft);

  /// Отправка ничего не создала (`409 turn_in_progress`) — забыть ключ
  /// и `message`, ввод оставить: повтор после конца того хода — новый ход,
  /// а сервер с тем же ключом отдал бы тот же `409`.
  Future<void> forgetSending(String caseId);

  /// Черновик под ключом [from] переходит к [to]. У [to] свой уже есть — он
  /// свежее (его писал экран, узнавший о деле), [from] стирается.
  Future<void> rebind({required String from, required String to});

  /// Ход принят — черновик дела больше не нужен: текст теперь в деле.
  Future<void> remove(String caseId);

  /// Все черновики — конец сессии: на устройство может войти другой человек.
  Future<void> clear();
}
