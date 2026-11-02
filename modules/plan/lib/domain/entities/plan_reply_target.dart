import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Куда ведёт «Пришёл ответ» у шага-ветки (D73): документ шага
/// `condition.depends_on_step` и подача по нему.
///
/// Подача есть ([submission] с `id`, D63) — её правка в S4.5b, ответ
/// пристава записывается в неё. Нет — S9 документа: там его отмечают
/// поданным, а ответ — уже в подаче.
class PlanReplyTarget extends Equatable {
  const PlanReplyTarget({required this.item, this.submission});

  /// Документ из каталога — первый документ шага, на который пришёл ответ.
  final CatalogItem item;

  /// Последняя подача по документу не раньше дня плана (`latestSince`, D62);
  /// `null` — по этому плану не подавали или подача без `id`.
  final Submission? submission;

  String get templateId => item.id;

  @override
  List<Object?> get props => [item, submission];
}
