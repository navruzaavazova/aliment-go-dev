import 'package:case_data/domain/entities/nearest_reply.dart';
import 'package:equatable/equatable.dart';

/// Сводка дела для карточки на S2 — `CaseSummary.digest` контракта (D69).
///
/// Считает сервер на дату запроса. Главное состояние карточки — `next_action`,
/// счётчики [counts] — остальные состояния того же дела. У черновика — нули.
///
/// [debtorShortName] — ПДн (`x-pii: true`): в модель не уходит, в логи
/// prod не пишется.
class CaseDigest extends Equatable {
  const CaseDigest({
    required this.submissions,
    required this.counts,
    this.planVersion,
    this.documents = 0,
    this.debtorShortName,
    this.nearestReply,
    this.factsUpdatedAt,
  });

  /// Сервер без `digest` — нули, а не падение.
  static const empty = CaseDigest(submissions: 0, counts: CaseCounts.zero);

  /// «Фамилия И. О.»; `null` — имя не заполнено.
  final String? debtorShortName;

  /// Сколько подач в деле.
  final int submissions;

  /// Версия текущего плана; `null` — плана нет (AG-0031, плашка удаления).
  final int? planVersion;

  /// Документы текущего плана (AG-0031, плашка удаления).
  final int documents;

  final CaseCounts counts;

  /// `null` — подач `waiting` и `check` нет (в том числе все «в пути»).
  final NearestReply? nearestReply;

  /// Последнее изменение `facts` — «факты изменились D».
  final DateTime? factsUpdatedAt;

  @override
  List<Object?> get props => [
    debtorShortName,
    submissions,
    planVersion,
    documents,
    counts,
    nearestReply,
    factsUpdatedAt,
  ];
}

/// Счётчики состояний дела — `CaseDigest.counts` контракта.
class CaseCounts extends Equatable {
  const CaseCounts({
    required this.appeals,
    required this.missingData,
    required this.readyToSubmit,
    required this.awaitingReply,
  });

  static const zero = CaseCounts(
    appeals: 0,
    missingData: 0,
    readyToSubmit: 0,
    awaitingReply: 0,
  );

  /// Подачи с документом-выходом, жалоба не подана.
  final int appeals;

  /// Документы текущего плана с `missing_fields`; `0`, пока идёт ход.
  final int missingData;

  /// Готовые документы плана без подачи; `0`, пока идёт ход.
  final int readyToSubmit;

  /// Подачи в `waiting`, `check`, `in_transit`.
  final int awaitingReply;

  @override
  List<Object?> get props => [
    appeals,
    missingData,
    readyToSubmit,
    awaitingReply,
  ];
}
