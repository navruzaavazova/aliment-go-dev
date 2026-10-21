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
  const CasesRefreshed({this.done});

  final Completer<void>? done;

  @override
  List<Object?> get props => [done];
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
