part of 'submissions_bloc.dart';

/// Состояние S4.5: подачи в порядке добавления и каталог для их названий.
class SubmissionsState extends Equatable {
  const SubmissionsState({
    this.submissions = const [],
    this.catalog,
    this.isLoadingCatalog = false,
    this.isSaving = false,
  });

  final List<Submission> submissions;

  /// `null` — каталог ещё не загружен или не загрузился.
  final Catalog? catalog;

  /// Первая загрузка каталога на входе в шаг. Пока она идёт, строк нет:
  /// иначе «ещё грузим» выглядело бы как «нет в каталоге», а правка
  /// открылась бы без документа.
  final bool isLoadingCatalog;

  /// Липкая кнопка нажата, шаг пишется.
  final bool isSaving;

  bool get hasSubmissions => submissions.isNotEmpty;

  /// Документ подачи; `null` — его нет в каталоге или каталога нет.
  CatalogItem? itemOf(Submission submission) => catalog?[submission.templateId];

  /// Форма правки строки [index].
  SubmissionFormArgs editArgsAt(int index) {
    final submission = submissions[index];

    return SubmissionFormArgs.edit(
      submission: submission,
      item: itemOf(submission),
    );
  }

  SubmissionsState copyWith({
    List<Submission>? submissions,
    Catalog? Function()? catalog,
    bool? isLoadingCatalog,
    bool? isSaving,
  }) => SubmissionsState(
    submissions: submissions ?? this.submissions,
    catalog: catalog == null ? this.catalog : catalog(),
    isLoadingCatalog: isLoadingCatalog ?? this.isLoadingCatalog,
    isSaving: isSaving ?? this.isSaving,
  );

  @override
  List<Object?> get props => <Object?>[
    submissions,
    catalog,
    isLoadingCatalog,
    isSaving,
  ];
}
