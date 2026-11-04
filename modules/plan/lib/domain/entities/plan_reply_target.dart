import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Куда ведёт «Пришёл ответ» у шага-ветки (D73): документ шага
/// `condition.depends_on_step` и подача по нему.
///
/// Подача есть ([submission] с `id`, D63) — её правка в S4.5b, ответ
/// пристава записывается в неё. Нет — S9 документа: там его отмечают
/// поданным, а ответ — уже в подаче.
///
/// Шаг спецблока ([blockId], AG-0039, П8): ответ записан — дальше ход
/// блока `{block_id, answers: []}`, а не «Обновить план» → S5.
class PlanReplyTarget extends Equatable {
  const PlanReplyTarget({required this.item, this.submission, this.blockId});

  /// Документ из каталога — первый документ шага, на который пришёл ответ.
  final CatalogItem item;

  /// Последняя подача по документу не раньше дня плана (`latestSince`, D62);
  /// `null` — по этому плану не подавали или подача без `id`.
  final Submission? submission;

  /// Блок шага с кнопкой — только блок из банка (D74); `null` — базовый
  /// шаг или блок вне банка: после ответа хода блока нет.
  final String? blockId;

  String get templateId => item.id;

  /// Та же цель у шага блока [blockId] (блок из банка).
  PlanReplyTarget withBlock(String? blockId) =>
      PlanReplyTarget(item: item, submission: submission, blockId: blockId);

  /// По подаче этого плана записан ответ пристава.
  bool get hasResponse =>
      (submission?.response ?? SubmissionResponse.none) !=
      SubmissionResponse.none;

  @override
  List<Object?> get props => [item, submission, blockId];
}
