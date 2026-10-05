import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Что открыть в форме подачи S4.5b.
///
/// Форма ничего не сохраняет сама и не знает ни анкеты, ни её черновика:
/// на вход — документ и, при правке, подача; на выход —
/// [SubmissionFormResult]. Так её возьмёт и отметка подачи из S9.
class SubmissionFormArgs extends Equatable {
  /// Новая подача документа [item], выбранного из каталога.
  SubmissionFormArgs.create(CatalogItem this.item)
    : templateId = item.id,
      submission = null;

  /// Правка сохранённой подачи. [item] — `null`, если документа подачи
  /// нет в текущей версии каталога: подача не теряется.
  SubmissionFormArgs.edit({
    required Submission this.submission,
    required this.item,
  }) : templateId = submission.templateId;

  final String templateId;
  final CatalogItem? item;

  /// Подача, которую правят; `null` — новая.
  final Submission? submission;

  bool get isEditing => submission != null;

  @override
  List<Object?> get props => [templateId, item, submission];
}

/// Чем закончилась форма. «Назад» — без результата: ничего не сохранено.
sealed class SubmissionFormResult extends Equatable {
  const SubmissionFormResult();
}

/// «Сохранить подачу» — подача проверена и готова к записи.
final class SubmissionSaved extends SubmissionFormResult {
  const SubmissionSaved(this.submission);

  final Submission submission;

  @override
  List<Object?> get props => [submission];
}

/// «Удалить подачу» подтверждено.
final class SubmissionDeleted extends SubmissionFormResult {
  const SubmissionDeleted();

  @override
  List<Object?> get props => const [];
}
