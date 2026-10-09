import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Шаг плана с документом-выходом — для S9 «в плане»: подзаголовок
/// «Шаг N · {название}», срок шага и день плана (AG-0022).
class ExitStep extends Equatable {
  const ExitStep({
    required this.planCreatedAt,
    this.number,
    this.title,
    this.deadline,
  });

  final DateTime planCreatedAt;
  final int? number;
  final String? title;
  final Deadline? deadline;

  @override
  List<Object?> get props => [planCreatedAt, number, title, deadline];
}
