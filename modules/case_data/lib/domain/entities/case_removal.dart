import 'package:equatable/equatable.dart';

/// Что удаляется после тоста «Отменить» (AG-0031).
sealed class CaseRemoval extends Equatable {
  const CaseRemoval();
}

/// Дело на сервере — `deleteCase`, затем его локальные данные.
final class CaseDeletion extends CaseRemoval {
  const CaseDeletion(this.caseId);

  final String caseId;

  @override
  List<Object?> get props => [caseId];
}

/// Анкета без дела — только черновик на устройстве (Д-107).
final class DraftDeletion extends CaseRemoval {
  const DraftDeletion();

  @override
  List<Object?> get props => [];
}
