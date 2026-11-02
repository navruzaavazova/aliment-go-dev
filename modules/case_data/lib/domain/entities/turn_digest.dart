import 'package:case_data/domain/entities/turn_failure_code.dart';
import 'package:case_data/domain/entities/turn_status.dart';
import 'package:equatable/equatable.dart';

/// Разбор — ход с ситуацией и следующие за ним ходы с ответами S7 — одной
/// строкой (`TurnDigest` контракта, D72). Строка ленты и событие хода на S10.
///
/// Текста ситуации нет: смысл разбора — [gist], его формулирует модель
/// без имён. Собирает разборы бэкенд.
class TurnDigest extends Equatable {
  const TurnDigest({
    required this.turnId,
    required this.caseId,
    required this.index,
    required this.status,
    required this.isFirst,
    required this.clarificationsCount,
    required this.isResumable,
    required this.createdAt,
    this.failureCode,
    this.gist,
    this.planVersion,
  });

  /// Последний ход разбора — по нему S6 и S7.
  final String turnId;

  final String caseId;

  /// Номер разбора в деле с 1 — «ход N»; не `Turn.index`.
  final int index;

  /// Статус последнего хода разбора; незнакомое — `unknown`.
  final TurnStatus status;

  /// Только у `failed`; незнакомое — `unknown`.
  final TurnFailureCode? failureCode;

  /// Суть без имён, ≤ 80. `null` — итога нет или суть не прошла проверку
  /// на ПДн: тогда название события по [isFirst]. Свободный текст модели
  /// по тексту человека — в логи не пишется (⏳ Q22).
  final String? gist;

  /// Раньше у дела не было разбора с итогом — «Ситуация описана», иначе
  /// «Ситуация изменилась».
  final bool isFirst;

  /// Сколько вопросов S7 отвечено — «N уточнений».
  final int clarificationsCount;

  /// Версия плана, которую дал разбор; `null` — плана не было.
  final int? planVersion;

  /// `need_info` можно продолжить на S7: текст ещё не стёрт по TTL.
  final bool isResumable;

  final DateTime createdAt;

  @override
  List<Object?> get props => [
    turnId,
    caseId,
    index,
    status,
    failureCode,
    gist,
    isFirst,
    clarificationsCount,
    planVersion,
    isResumable,
    createdAt,
  ];
}
