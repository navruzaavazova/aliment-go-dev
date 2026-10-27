import 'dart:async';

import 'package:case_data/case_data.dart';
import 'package:cases/domain/repository_interfaces/cases_prefs_repository.dart';
import 'package:cases/domain/usecases/rename_case_use_case.dart';
import 'package:cases/domain/usecases/set_case_archived_use_case.dart';
import 'package:mocktail/mocktail.dart';

class MockSetArchived extends Mock implements SetCaseArchivedUseCase {}

class MockRenameCase extends Mock implements RenameCaseUseCase {}

/// Очередь удаления в памяти: тест решает, удалось ли удаление.
class FakeRemovalQueue implements CaseRemovalQueue {
  final Set<CaseRemoval> waiting = {};
  final List<CaseRemoval> sent = [];

  /// Что [flush] «не смог» удалить.
  final Set<CaseRemoval> failing = {};

  final StreamController<CaseRemoval> _failures =
      StreamController<CaseRemoval>.broadcast(sync: true);
  final StreamController<CaseRemoval> _scheduled =
      StreamController<CaseRemoval>.broadcast(sync: true);

  @override
  Set<String> get pendingCaseIds => {
    for (final removal in waiting)
      if (removal is CaseDeletion) removal.caseId,
  };

  @override
  bool get isDraftPending => waiting.contains(const DraftDeletion());

  @override
  Stream<CaseRemoval> get failures => _failures.stream;

  @override
  Stream<CaseRemoval> get scheduled => _scheduled.stream;

  @override
  void schedule(CaseRemoval removal) {
    waiting.add(removal);
    _scheduled.add(removal);
  }

  @override
  bool undo(CaseRemoval removal) => waiting.remove(removal);

  @override
  Future<void> flush({CaseRemoval? only}) async {
    final batch = only == null
        ? waiting.toList()
        : [if (waiting.contains(only)) only];
    waiting.removeAll(batch);
    for (final removal in batch) {
      sent.add(removal);
      if (failing.contains(removal)) _failures.add(removal);
    }
  }
}

class FakeCasesPrefs implements CasesPrefsRepository {
  bool collapsed = true;

  @override
  bool get isArchivedCollapsed => collapsed;

  @override
  Future<void> setArchivedCollapsed({required bool isCollapsed}) async =>
      collapsed = isCollapsed;
}
