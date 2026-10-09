import 'package:documents/domain/entities/document_target.dart';
import 'package:documents/domain/entities/mark_submission_outcome.dart';
import 'package:flutter/widgets.dart';
import 'package:reference/reference.dart';

/// Выходы с S9.
abstract interface class DocumentRouter {
  /// «Отметить» и «Отметить ещё раз» — форма отметки подачи документа [item]
  /// поверх S9 (AG-0022). `null` — «назад» с формы, ничего не записано.
  Future<MarkSubmissionOutcome?> markSubmission(
    BuildContext context, {
    required DocumentTarget target,
    required CatalogItem item,
  });

  /// «Мои подачи» поверх S9-submitted (AG-0023) по делу [target] с
  /// названием [caseTitle]. `true` — подачи меняли: S9 и S8 перечитать.
  Future<bool> openSubmissions(
    BuildContext context, {
    required DocumentTarget target,
    required String caseTitle,
  });

  /// Назад на S8. [changed] — факты сохранены или документ собран: S8
  /// перечитывает план без скелета (D61).
  void back(BuildContext context, {required bool changed});
}
