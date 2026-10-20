import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Куда ведёт «Открыть жалобу» из «Сейчас»: S9 жалобы [templateId] —
/// со шагом плана ([step]) или шаблоном каталога (`step == null`).
class ComplaintTarget extends Equatable {
  const ComplaintTarget({
    required this.caseId,
    required this.templateId,
    this.turnId,
    this.step,
  });

  final String caseId;
  final String templateId;

  /// Ход текущего плана — S9 открывает с ним «Мои подачи».
  final String? turnId;

  final ComplaintStep? step;

  @override
  List<Object?> get props => [caseId, templateId, turnId, step];
}

/// Шаг плана с жалобой — подзаголовок S9 и срок «Отметить» (D62).
class ComplaintStep extends Equatable {
  const ComplaintStep({
    required this.number,
    required this.title,
    required this.planCreatedAt,
    this.deadline,
  });

  final int number;
  final String title;
  final Deadline? deadline;
  final DateTime planCreatedAt;

  @override
  List<Object?> get props => [number, title, deadline, planCreatedAt];
}
