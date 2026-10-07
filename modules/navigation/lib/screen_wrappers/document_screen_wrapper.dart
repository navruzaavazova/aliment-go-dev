import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/document_router_impl.dart';

/// Враппер S9 «Документ» поверх S8. Документ, его паспорт и поля экран
/// перечитывает с сервера, шаг — только для подзаголовка. Закрывается
/// с `true`, если на S9 сохранили факты или собрали документ (D61).
@RoutePage()
class DocumentScreenWrapper extends StatelessWidget {
  const DocumentScreenWrapper({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
    super.key,
  });

  final String caseId;
  final String templateId;
  final int? stepNumber;
  final String? stepTitle;

  @override
  Widget build(BuildContext context) => DocumentScreen(
    target: DocumentTarget(
      caseId: caseId,
      templateId: templateId,
      stepNumber: stepNumber,
      stepTitle: stepTitle,
    ),
    router: const DocumentRouterImpl(),
  );
}
