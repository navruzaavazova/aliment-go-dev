import 'package:equatable/equatable.dart';

/// Что скачивается с S8 (D56).
sealed class PlanDownloadTarget extends Equatable {
  const PlanDownloadTarget();
}

/// Архив готовых документов «сейчас» и «потом».
final class PlanDownloadAll extends PlanDownloadTarget {
  const PlanDownloadAll({required this.archiveName});

  /// `Документы по алиментам {дата}.zip` — из словаря.
  final String archiveName;

  @override
  List<Object?> get props => [archiveName];
}

/// Один документ — иконка `download` в строке.
final class PlanDownloadDocument extends PlanDownloadTarget {
  const PlanDownloadDocument(this.templateId);

  final String templateId;

  @override
  List<Object?> get props => [templateId];
}
