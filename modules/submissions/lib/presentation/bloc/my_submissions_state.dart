part of 'my_submissions_bloc.dart';

/// Состояния «Мои подачи» (SPEC AG-0023 §2.1).
enum MySubmissionsPhase {
  /// Дело и каталог грузятся — скелеты карточек.
  loading,

  /// Подач нет — «Подач пока нет» без вкладок.
  empty,

  /// Список по вкладкам.
  list,

  /// Не загрузилось — по [MySubmissionsState.error].
  error,
}

/// Какая ошибка: от неё текст и выход.
enum MySubmissionsError {
  /// Нет сети — «Повторить».
  offline,

  /// Сервер — «Повторить».
  server,

  /// Дела нет — «К списку дел».
  notFound,
}

class MySubmissionsState extends Equatable {
  const MySubmissionsState({
    required this.target,
    this.phase = MySubmissionsPhase.loading,
    this.data,
    this.tab = SubmissionTab.active,
    this.error,
    this.changed = false,
  });

  final SubmissionsTarget target;
  final MySubmissionsPhase phase;
  final MySubmissionsData? data;
  final SubmissionTab tab;
  final MySubmissionsError? error;

  /// Подачи меняли или на S9 что-то сохранили — S8 перечитает план.
  final bool changed;

  /// Подачи выбранной вкладки.
  List<SubmissionItem> get items => data?.itemsIn(tab) ?? const [];

  /// Дело завершено — только чтение (AG-0031, Д-111). Незнакомый статус —
  /// как в работе.
  bool get isReadOnly => data?.caseEntity.isArchived ?? false;

  /// Дата завершения для баннера и подзаголовка; без даты от сервера —
  /// последняя правка дела. `null` — дело в работе.
  DateTime? get archivedAt {
    final caseEntity = data?.caseEntity;
    if (caseEntity == null || !caseEntity.isArchived) return null;

    return caseEntity.archivedAt ?? caseEntity.updatedAt;
  }

  MySubmissionsState copyWith({
    MySubmissionsPhase? phase,
    MySubmissionsData? data,
    SubmissionTab? tab,
    MySubmissionsError? error,
    bool? changed,
  }) => MySubmissionsState(
    target: target,
    phase: phase ?? this.phase,
    data: data ?? this.data,
    tab: tab ?? this.tab,
    error: error ?? this.error,
    changed: changed ?? this.changed,
  );

  @override
  List<Object?> get props => [target, phase, data, tab, error, changed];
}
