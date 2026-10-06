import 'package:flutter/widgets.dart';
import 'package:intake/presentation/submission_form/submission_form_args.dart';
import 'package:reference/reference.dart';

/// Переходы формы подачи S4.5b. Реализация — в модуле навигации.
abstract interface class SubmissionFormRouter {
  /// «Изменить» у документа — выбор документа поверх формы, текущий
  /// отмечен. `null` — вернулись «назад», документ прежний.
  Future<CatalogItem?> changeDocument(
    BuildContext context, {
    required String currentId,
  });

  /// Подтверждение «Удалить подачу?» с названием документа [title].
  /// `true` — удалить.
  Future<bool> confirmDelete(BuildContext context, {required String title});

  /// Форма закончена — закрыть её с [result]. Новую подачу выбор
  /// документа под формой отдаёт дальше и закрывается сам.
  void finish(BuildContext context, SubmissionFormResult result);

  /// «Назад» — без сохранения (SPEC §2): новая — в выбор документа,
  /// правка — в S4.5.
  void close(BuildContext context);
}
