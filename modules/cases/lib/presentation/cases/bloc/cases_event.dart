part of 'cases_bloc.dart';

sealed class CasesEvent extends BaseEvent {
  const CasesEvent();
}

/// Загрузить со скелетами: экран открыт или «Повторить».
final class CasesRequested extends CasesEvent {
  const CasesRequested();
}

/// Тихо перезапросить: вернулись на S2 или pull-to-refresh ([done] —
/// когда убрать индикатор).
final class CasesRefreshed extends CasesEvent {
  const CasesRefreshed({this.done, this.isUserInitiated = true});

  final Completer<void>? done;

  /// Человек сам попросил обновить — pull-to-refresh или «Повторить»
  /// в тосте. Возврат на S2 — нет: тост «из кэша» он не повторяет (D70).
  final bool isUserInitiated;

  @override
  List<Object?> get props => [done, isUserInitiated];
}

/// Кнопка карточки «Сейчас» или карточки шита.
final class CasesNowActionTapped extends CasesEvent {
  const CasesNowActionTapped(this.item);

  final NowItem item;

  @override
  List<Object?> get props => [item];
}

/// Карточка шита вне кнопки — S3 дела.
final class CasesNowCaseTapped extends CasesEvent {
  const CasesNowCaseTapped(this.item);

  final NowItem item;

  @override
  List<Object?> get props => [item];
}

/// Карточка дела в списке.
final class CasesCaseTapped extends CasesEvent {
  const CasesCaseTapped(this.item);

  final CaseListItem item;

  @override
  List<Object?> get props => [item];
}

/// «Ещё N дел требуют действия».
final class CasesMoreTapped extends CasesEvent {
  const CasesMoreTapped();
}

/// «Новое дело» и «Завести первое дело».
final class CasesNewCaseTapped extends CasesEvent {
  const CasesNewCaseTapped();
}

/// «У меня уже есть аккаунт».
final class CasesLoginTapped extends CasesEvent {
  const CasesLoginTapped();
}

/// Аватар в шапке — профиль S11 у гостя и вошедшего (D71).
final class CasesProfileTapped extends CasesEvent {
  const CasesProfileTapped();
}

/// Завершённое дело в «Завершённых» — S3 только для чтения (AG-0031).
final class CasesArchivedTapped extends CasesEvent {
  const CasesArchivedTapped(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

/// «Завершённые · N» — свернуть или раскрыть (AG-0031).
final class CasesArchivedToggled extends CasesEvent {
  const CasesArchivedToggled();
}

/// Долгое нажатие на карточку — шит «Действия с делом» (AG-0031, Д-106).
/// [summary] `null` — анкета без дела на шаге [draftStep].
final class CasesActionsRequested extends CasesEvent {
  const CasesActionsRequested({this.summary, this.draftStep});

  final CaseSummary? summary;
  final IntakeProgress? draftStep;

  @override
  List<Object?> get props => [summary, draftStep];
}

/// Пункт шита выбран.
final class CasesActionChosen extends CasesEvent {
  const CasesActionChosen(this.action, {this.summary, this.draftStep});

  final CaseAction action;
  final CaseSummary? summary;
  final IntakeProgress? draftStep;

  @override
  List<Object?> get props => [action, summary, draftStep];
}

/// «Удалить» в диалоге — карточка пропадает, тост «Отменить» (SPEC §3).
final class CasesDeleteConfirmed extends CasesEvent {
  const CasesDeleteConfirmed(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// Удаление встало в очередь — здесь или на S3: скрыть карточку, тост.
final class CasesRemovalScheduled extends CasesEvent {
  const CasesRemovalScheduled(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// «Отменить» в тосте удаления.
final class CasesRemovalUndone extends CasesEvent {
  const CasesRemovalUndone(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// Тост удаления закрылся без «Отменить» — уходит его удаление; у других
/// удалений свои тосты (вытеснение тоста — тоже закрытие).
final class CasesRemovalToastClosed extends CasesEvent {
  const CasesRemovalToastClosed(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// Удаление не ушло — карточка вернулась (сигнал очереди).
final class CasesRemovalFailed extends CasesEvent {
  const CasesRemovalFailed(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// «Повторить» после неудачного удаления — сразу, без второго тоста.
final class CasesRemovalRetried extends CasesEvent {
  const CasesRemovalRetried(this.removal);

  final CaseRemoval removal;

  @override
  List<Object?> get props => [removal];
}

/// «Завершить» в диалоге — или «Повторить» после ошибки.
final class CasesArchiveConfirmed extends CasesEvent {
  const CasesArchiveConfirmed(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

/// «Вернуть в работу» в шите — без диалога (SPEC §4); и «Повторить».
final class CasesRestoreRequested extends CasesEvent {
  const CasesRestoreRequested(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}
