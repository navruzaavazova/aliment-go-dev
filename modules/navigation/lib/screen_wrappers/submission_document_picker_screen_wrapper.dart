import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/change_document_picker_router_impl.dart';
import 'package:navigation/router_impls/new_submission_document_picker_router_impl.dart';

/// Враппер временного выбора документа подачи (вместо S4.5a до AG-0020).
///
/// Два входа — два роутера, экран один:
/// - без [currentId] — новая подача из S4.5: выбор открывает форму поверх,
///   её итог выбор отдаёт дальше и закрывается сам (`SubmissionFormResult`);
/// - с [currentId] — «Изменить» в форме: выбор возвращает `CatalogItem`.
@RoutePage()
class SubmissionDocumentPickerScreenWrapper extends StatelessWidget {
  const SubmissionDocumentPickerScreenWrapper({this.currentId, super.key});

  final String? currentId;

  @override
  Widget build(BuildContext context) => DocumentPickerScreen(
    currentId: currentId,
    router: currentId == null
        ? const NewSubmissionDocumentPickerRouterImpl()
        : const ChangeDocumentPickerRouterImpl(),
  );
}
