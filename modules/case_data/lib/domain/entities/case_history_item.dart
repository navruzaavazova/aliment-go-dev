import 'package:alimony_core/alimony_core.dart';
import 'package:case_data/domain/entities/clarification.dart';
import 'package:case_data/domain/entities/turn_digest.dart';
import 'package:equatable/equatable.dart';

/// Событие журнала дела S10 (`CaseEvent` контракта, D72). Незнакомый вид
/// и событие не по схеме в домен не попадают — маппер их пропускает (D15).
sealed class CaseHistoryItem extends Equatable {
  const CaseHistoryItem({required this.id, required this.at});

  final String id;

  /// Когда случилось — по нему лента по дням.
  final DateTime at;

  @override
  List<Object?> get props => [id, at];
}

/// «Дело создано» — есть всегда.
class HistoryCaseCreated extends CaseHistoryItem {
  const HistoryCaseCreated({required super.id, required super.at});
}

/// Разбор с уточнениями — раскрывается на месте.
class HistoryTurn extends CaseHistoryItem {
  const HistoryTurn({
    required super.id,
    required super.at,
    required this.digest,
    required this.clarifications,
  });

  final TurnDigest digest;
  final List<Clarification> clarifications;

  @override
  List<Object?> get props => [...super.props, digest, clarifications];
}

/// Версия плана — S8 в архиве, у текущей — S8 по [turnId].
class HistoryPlanVersion extends CaseHistoryItem {
  const HistoryPlanVersion({
    required super.id,
    required super.at,
    required this.version,
    required this.turnId,
    required this.stepsCount,
    required this.documentsCount,
    required this.isCurrent,
  });

  final int version;

  /// Ход, давший версию.
  final String turnId;

  final int stepsCount;
  final int documentsCount;
  final bool isCurrent;

  @override
  List<Object?> get props => [
    ...super.props,
    version,
    turnId,
    stepsCount,
    documentsCount,
    isCurrent,
  ];
}

/// Подачи одного дня — «Мои подачи». С бэкенда приходит событие на день
/// и канал (один канал в [channels]); S10 склеивает подачи дня в одно
/// событие с суммой и всеми каналами (D79).
class HistorySubmission extends CaseHistoryItem {
  const HistorySubmission({
    required super.id,
    required super.at,
    required this.count,
    required this.channels,
  });

  final int count;

  /// Каналы подач; незнакомый — `unknown`.
  final Set<SubmissionChannel> channels;

  @override
  List<Object?> get props => [...super.props, count, channels];
}

/// Ответ пристава по подаче — «Мои подачи».
class HistoryResponse extends CaseHistoryItem {
  const HistoryResponse({
    required super.id,
    required super.at,
    required this.submissionId,
    required this.templateId,
    required this.response,
    this.appealDueAt,
  });

  final String submissionId;
  final String templateId;

  /// Незнакомое — `unknown`.
  final SubmissionResponse response;

  /// Срок жалобы; `null` — срока нет.
  final DateTime? appealDueAt;

  @override
  List<Object?> get props => [
    ...super.props,
    submissionId,
    templateId,
    response,
    appealDueAt,
  ];
}

/// Документы отданы пользователю — «Скачать» или «Поделиться» на S9,
/// `download` или «Скачать все» на S8 (AG-0046, D80). Повторы дня с тем же
/// набором склеивает бэкенд, обновляя [at].
///
/// Один документ — S9; больше одного — набор «Скачать все», S8.
class HistoryDocumentsPrepared extends CaseHistoryItem {
  const HistoryDocumentsPrepared({
    required super.id,
    required super.at,
    required this.templateIds,
  });

  /// Не пусто.
  final List<String> templateIds;

  @override
  List<Object?> get props => [...super.props, templateIds];
}
