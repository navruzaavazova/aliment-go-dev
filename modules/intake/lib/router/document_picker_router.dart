import 'package:flutter/widgets.dart';
import 'package:reference/reference.dart';

/// Переходы временного выбора документа (вместо каталога S4.5a до AG-0020).
///
/// Что делать с выбранным документом, решает реализация в модуле навигации:
/// для новой подачи — открыть поверх форму и отдать её итог дальше,
/// из «Изменить» в форме — вернуть документ.
abstract interface class DocumentPickerRouter {
  Future<void> pick(BuildContext context, CatalogItem item);

  /// «Назад» — ничего не выбрано.
  void close(BuildContext context);
}
