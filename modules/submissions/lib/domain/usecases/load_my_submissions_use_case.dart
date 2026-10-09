import 'dart:async';

import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:core_contracts/core_contracts.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';
import 'package:submissions/domain/entities/my_submissions_data.dart';
import 'package:submissions/domain/entities/submissions_target.dart';
import 'package:submissions/domain/my_submissions_builder.dart';

/// «Мои подачи»: дело и ход — параллельно, затем каталог по документам
/// подач и выходов (AG-0023).
///
/// - Ход нужен только для шага выхода «в плане»: его ошибка список не
///   роняет — выходы тогда открываются «из каталога». План — только из
///   хода `ready`.
/// - Дело и ход, которые уже пришли, запоминаются: «Повторить» добирает
///   недостающее. Дело из итога формы ([LoadMySubmissionsParams.caseEntity])
///   заменяет запомненное — экран обновляется без `getCase`.
/// - `404` дела — `CaseNotFoundFailure`, повторять нечего.
class LoadMySubmissionsUseCase
    extends UseCase<MySubmissionsData, LoadMySubmissionsParams> {
  LoadMySubmissionsUseCase({
    required this._caseRepository,
    required this._turnRepository,
    required this._catalogRepository,
  });

  final CaseRepository _caseRepository;
  final TurnRepository _turnRepository;
  final CatalogRepository _catalogRepository;

  Case? _case;
  Plan? _plan;
  bool _isTurnLoaded = false;

  /// Забыть дело — следующий вызов перечитает его (подачи нет, возврат
  /// с S9 с изменениями).
  void forgetCase() => _case = null;

  @override
  Future<MySubmissionsData> makeRequest(LoadMySubmissionsParams params) async {
    final target = params.target;
    _case = params.caseEntity ?? _case;
    await Future.wait<void>([
      if (_case == null) _loadCase(target),
      if (!_isTurnLoaded) _loadPlan(target),
    ]);

    final caseEntity = _case;
    if (caseEntity == null) throw StateError('Дело загружено, но его нет');

    final ids = <String>{
      for (final submission in caseEntity.facts.submissions)
        submission.templateId,
      for (final track in caseEntity.submissionTracks) ?track.exitTemplateId,
    };
    final catalog = await _catalogRepository.get(ensureIds: ids);

    return MySubmissionsBuilder.build(
      caseEntity: caseEntity,
      catalog: catalog,
      plan: _plan,
    );
  }

  Future<void> _loadCase(SubmissionsTarget target) async {
    _case = await _caseRepository.getCase(caseId: target.caseId);
  }

  Future<void> _loadPlan(SubmissionsTarget target) async {
    final turnId = target.turnId;
    if (turnId == null) {
      _isTurnLoaded = true;

      return;
    }

    try {
      final snapshot = await _turnRepository.getTurn(
        caseId: target.caseId,
        turnId: turnId,
      );
      _plan = switch (snapshot.turn.result) {
        ReadyTurnResult(:final plan) => plan,
        _ => null,
      };
      _isTurnLoaded = true;
    } on Object {
      // Ход не обязателен: без него выходы — «из каталога». Повтор
      // попробует снова.
      _plan = null;
    }
  }
}

/// Чьи подачи и, если есть, дело из итога формы — собрать экран из него
/// без `getCase`.
class LoadMySubmissionsParams extends Equatable {
  const LoadMySubmissionsParams(this.target, {this.caseEntity});

  final SubmissionsTarget target;
  final Case? caseEntity;

  @override
  List<Object?> get props => [target, caseEntity];
}
