import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Этап строки PDF-инструкции (SPEC AG-0047 §4).
enum PlanGuidePhase { idle, downloading, downloaded, failed }

/// Состояние справочного PDF на S8: этап и файл на устройстве. Живёт
/// в `PlanBloc`, а не в плане: меняется без перезагрузки плана и переживает
/// тихую перезагрузку (D61).
class PlanGuideStatus extends Equatable {
  const PlanGuideStatus(this.phase, [this.file]);

  static const PlanGuideStatus idle = PlanGuideStatus(PlanGuidePhase.idle);

  final PlanGuidePhase phase;

  /// Файл на устройстве — при [PlanGuidePhase.downloaded].
  final GuideFile? file;

  @override
  List<Object?> get props => [phase, file];
}
