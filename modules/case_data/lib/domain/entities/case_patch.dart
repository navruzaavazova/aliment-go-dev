import 'package:equatable/equatable.dart';

/// Правка дела, а не фактов — `updateCase` (AG-0031). Одно действие
/// за запрос: шит делает либо одно, либо другое.
sealed class CasePatch extends Equatable {
  const CasePatch();
}

/// Своё название; `null` — снова название из плана.
final class CaseRename extends CasePatch {
  const CaseRename(this.customTitle);

  final String? customTitle;

  @override
  List<Object?> get props => [customTitle];
}

/// Завершить дело (`archived`) или вернуть в работу (`active`).
final class CaseArchive extends CasePatch {
  const CaseArchive({required this.isArchived});

  final bool isArchived;

  @override
  List<Object?> get props => [isArchived];
}
