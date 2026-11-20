import 'package:common_base/services.dart';
import 'package:equatable/equatable.dart';

/// Черновик анкеты на устройстве — для списка дел и «Нового дела» (D68).
///
/// Живёт в домене дела, а не в анкете: о черновике нужно знать списку дел,
/// а фича от фичи не зависит (D46). Реализация — отправка анкеты, та же,
/// что `PendingCaseService`: записи в черновик идут одной очередью (D45).
abstract interface class LocalIntakeDraftService implements CaseLocalData {
  /// Что с черновиком; `null` — черновика нет. Без сети, исключений
  /// не бросает: не прочитался — как нет.
  Future<LocalIntakeDraft?> status();

  /// Подготовить анкету к новому делу. Исключений не бросает.
  ///
  /// Черновика нет — [StartNewFresh]. Анкета не закончена —
  /// [StartNewContinue]: её и продолжаем. Закончена — дослать неотправленное,
  /// стереть черновик и [StartNewFresh]; дослать не вышло — [StartNewFailed],
  /// черновик на месте. Гость с законченной анкетой — [StartNewLoginRequired]:
  /// дело без входа не создать, а стирать анкету нельзя (D68). Черновик
  /// не прочитался — [StartNewFailed] `storage`: поверх него новую анкету
  /// не начинаем.
  Future<StartNewCaseResult> startNew();

  /// Удалить анкету без дела (AG-0031, Д-107): дела на сервере нет,
  /// стирается только черновик на устройстве. Исключений не бросает.
  ///
  /// Шла отправка и создала дело — черновик не стирается, возвращается
  /// `case_id`: удалять теперь дело, черновик сотрёт [forget]. Иначе `null`.
  Future<String?> discard();

  /// Дело удалено (AG-0031): черновик с этим `case_id` стирается,
  /// «Новое дело» начнёт чистую анкету. Чужой черновик не трогается.
  @override
  Future<void> forget(String caseId);
}

/// Черновик анкеты: пройдены ли все шаги, на каком шаге она откроется
/// и создано ли по нему дело.
class LocalIntakeDraft extends Equatable {
  const LocalIntakeDraft({
    required this.finished,
    this.step = 1,
    this.stepCount = fullStepCount,
    this.caseId,
  });

  /// Шагов в полной ветке анкеты — «Возбуждено» (D73).
  static const int fullStepCount = 7;

  /// Все шаги анкеты пройдены.
  final bool finished;

  /// Номер шага 1…[stepCount], на котором анкета откроется, в порядке
  /// прохождения — «анкета N из M» на карточке дела (D69).
  final int step;

  /// Шагов в ветке анкеты по статусу производства: 7 — «Возбуждено»,
  /// 5 — «Окончено» (D73); «Не возбуждено» — по ответу о листе: 2 — «Да»,
  /// 4 — «Нет» и без ответа (D84).
  final int stepCount;

  /// Дело на сервере; `null` — ещё не создано (гость, нет сети).
  final String? caseId;

  /// «Анкета N из M» — шаг и всего шагов ветки.
  IntakeProgress get progress => IntakeProgress(step: step, total: stepCount);

  @override
  List<Object?> get props => [finished, step, stepCount, caseId];
}

/// Где анкета без дела: шаг [step] из [total] шагов ветки — «анкета N
/// из M» на карточке, в шите дела и диалогах удаления и выхода (D69, D73).
class IntakeProgress extends Equatable {
  const IntakeProgress({required this.step, required this.total});

  final int step;
  final int total;

  @override
  List<Object?> get props => [step, total];
}

/// Чем кончилось [LocalIntakeDraftService.startNew].
sealed class StartNewCaseResult extends Equatable {
  const StartNewCaseResult();

  @override
  List<Object?> get props => [];
}

/// Анкета чистая — открыть её с первого шага.
final class StartNewFresh extends StartNewCaseResult {
  const StartNewFresh();
}

/// Анкета не закончена — открыть её, она продолжит с места остановки.
final class StartNewContinue extends StartNewCaseResult {
  const StartNewContinue();
}

/// Гость с законченной анкетой: сначала вход, после него анкета уйдёт
/// на сервер, и «Новое дело» начнёт чистую.
final class StartNewLoginRequired extends StartNewCaseResult {
  const StartNewLoginRequired();
}

/// Законченную анкету не удалось дослать — черновик не тронут.
final class StartNewFailed extends StartNewCaseResult {
  const StartNewFailed(this.reason);

  final StartNewFailure reason;

  @override
  List<Object?> get props => [reason];
}

enum StartNewFailure {
  /// Нет сети или таймаут.
  noConnection,

  /// Сервер ответил ошибкой.
  server,

  /// Черновик не прочитался или не записался.
  storage,
}
