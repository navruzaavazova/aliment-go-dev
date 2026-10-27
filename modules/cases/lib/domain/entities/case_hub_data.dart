import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/case_data.dart';
import 'package:cases/domain/entities/case_state.dart';
import 'package:equatable/equatable.dart';
import 'package:reference/reference.dart';

/// Состояние хаба S3 (D68, `02 Дела`).
enum CaseHubKind {
  /// План есть и актуален — «Ситуация изменилась».
  plan,

  /// План устарел — «Обновить план», рядом «Ситуация изменилась».
  stale,

  /// Плана нет — «Описать ситуацию».
  draft,

  /// Последний ход — `stop`: как черновик, главное действие —
  /// «Что делать дальше» (S8 stop).
  stop,
}

/// Всё, что рисует S3. [facts] — с ПДн: живут в памяти экрана, на
/// устройстве не кэшируются (AG-0015).
class CaseHubData extends Equatable {
  const CaseHubData({
    required this.caseId,
    required this.title,
    required this.kind,
    required this.facts,
    required this.updatedAt,
    required this.catalog,
    this.state = const CaseState(),
    this.plan,
    this.documents,
    this.stopTurnId,
    this.activeTurnId,
    this.canFillIntake = false,
    this.summary,
  });

  /// Дело карточкой списка — шит действий и плашка удаления (AG-0031);
  /// `null` — действий нет.
  final CaseSummary? summary;

  /// Завершено — только чтение (AG-0031).
  bool get isArchived => summary?.isArchived ?? false;

  DateTime? get archivedAt => summary?.archivedAt;

  /// Подач в деле — строка «Мои подачи · N» у завершённого дела;
  /// `0` — строки нет.
  int get submissionCount => facts.submissions.length;

  /// Документов плана — строка «Документы · N» у завершённого дела:
  /// счётчики документов, без них — документы плана; `0` или плана
  /// нет — строки нет.
  int get planDocumentCount =>
      plan == null ? 0 : documents?.total ?? plan?.documentCount ?? 0;

  final String caseId;
  final String title;
  final CaseHubKind kind;
  final Facts facts;

  /// Последнее изменение дела — дата в плашке «план устарел».
  final DateTime updatedAt;

  /// Каталог — названия прошлых подач в фактах.
  final Catalog catalog;

  /// Главное состояние — пилюля сводки, как на карточке S2 (П-2, D69);
  /// без `kind` — без пилюли.
  final CaseState state;

  /// Сводка плана; `null` — плана нет.
  final PlanDigest? plan;

  /// Счётчики документов плана; `null` — плана нет.
  final DocumentCounts? documents;

  /// Ход со `stop` — его открывает «Что делать дальше».
  final String? stopTurnId;

  /// Идёт разбор — главное действие ведёт на ожидание S6 этого хода,
  /// а не запускает новый (followups §11).
  final String? activeTurnId;

  bool get isProcessing => activeTurnId != null;

  /// Анкета этого дела — на устройстве и не закончена: у незаполненных
  /// секций — «Заполнить» (D68).
  final bool canFillIntake;

  @override
  List<Object?> get props => [
    caseId,
    title,
    kind,
    facts,
    updatedAt,
    catalog,
    state,
    plan,
    documents,
    stopTurnId,
    activeTurnId,
    canFillIntake,
    summary,
  ];
}

/// «Текущий план» на S3.
class PlanDigest extends Equatable {
  const PlanDigest({
    required this.turnId,
    required this.summary,
    required this.stepCount,
    required this.documentCount,
    required this.version,
    required this.createdAt,
    this.nearestDeadline,
  });

  /// Ход плана — по нему открывается S8.
  final String turnId;
  final String summary;
  final int stepCount;

  /// Документы плана, известные каталогу.
  final int documentCount;

  /// Ближайший срок не раньше сегодня; `null` — посчитанных сроков нет.
  final DateTime? nearestDeadline;

  final int version;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    turnId,
    summary,
    stepCount,
    documentCount,
    nearestDeadline,
    version,
    createdAt,
  ];
}

/// Документы плана: готовы и ждут данных (D68). «Шаблон готовится» не
/// считается; «в работе» не определено (⏳ Q23).
class DocumentCounts extends Equatable {
  const DocumentCounts({required this.ready, required this.missing});

  final int ready;
  final int missing;

  int get total => ready + missing;

  @override
  List<Object?> get props => [ready, missing];
}
