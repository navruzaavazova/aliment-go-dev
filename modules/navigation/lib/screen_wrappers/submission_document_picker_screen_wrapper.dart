import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:intake/intake.dart';
import 'package:navigation/router_impls/case_submission_document_picker_router_impl.dart';
import 'package:navigation/router_impls/change_document_picker_router_impl.dart';
import 'package:navigation/router_impls/new_submission_document_picker_router_impl.dart';

/// Враппер каталога документов подачи S4.5a (AG-0020).
///
/// Три входа — три роутера, экран один:
/// - без [currentId] и [caseId] — новая подача из S4.5: выбор открывает
///   форму поверх, её итог выбор отдаёт дальше и закрывается сам
///   (`SubmissionFormResult`);
/// - с [caseId] — «Отметить подачу» в «Мои подачи» (AG-0023): форма поверх
///   сама пишет подачу в дело, итог — так же дальше;
/// - с [currentId] — «Изменить» в форме: выбор возвращает `CatalogItem`.
@RoutePage()
class SubmissionDocumentPickerScreenWrapper extends StatelessWidget {
  const SubmissionDocumentPickerScreenWrapper({
    this.currentId,
    this.caseId,
    super.key,
  });

  final String? currentId;
  final String? caseId;

  @override
  Widget build(BuildContext context) {
    final forCase = caseId;

    return DocumentPickerScreen(
      currentId: currentId,
      router: switch ((currentId, forCase)) {
        (final String _, _) => const ChangeDocumentPickerRouterImpl(),
        (null, final String id) => CaseSubmissionDocumentPickerRouterImpl(
          caseId: id,
        ),
        (null, null) => const NewSubmissionDocumentPickerRouterImpl(),
      },
    );
  }
}
