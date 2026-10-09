import 'package:alimony_core/alimony_core.dart';
import 'package:auto_route/auto_route.dart';
import 'package:documents/documents.dart';
import 'package:flutter/widgets.dart';
import 'package:navigation/router_impls/document_router_impl.dart';

/// Враппер S9 «Документ» поверх S8. Документ, его паспорт и поля экран
/// перечитывает с сервера, шаг — только для подзаголовка; срок шага и день
/// плана — для отметки подачи и ПОДАНО (AG-0022). Закрывается с `true`,
/// если на S9 сохранили факты, собрали документ или отметили подачу (D61).
@RoutePage()
class DocumentScreenWrapper extends StatelessWidget {
  const DocumentScreenWrapper({
    required this.caseId,
    required this.templateId,
    this.stepNumber,
    this.stepTitle,
    this.deadline,
    this.planCreatedAt,
    this.turnId,
    this.entry = DocumentEntry.plan,
    super.key,
  });

  final String caseId;
  final String templateId;
  final int? stepNumber;
  final String? stepTitle;
  final Deadline? deadline;
  final DateTime? planCreatedAt;

  /// Ход плана — S9-submitted открывает с ним «Мои подачи» (AG-0023).
  final String? turnId;

  /// Откуда открыт: план, «Мои подачи» со шагом или «из каталога».
  final DocumentEntry entry;

  @override
  Widget build(BuildContext context) => DocumentScreen(
    target: DocumentTarget(
      caseId: caseId,
      templateId: templateId,
      stepNumber: stepNumber,
      stepTitle: stepTitle,
      deadline: deadline,
      planCreatedAt: planCreatedAt,
      turnId: turnId,
      entry: entry,
    ),
    router: const DocumentRouterImpl(),
  );
}
