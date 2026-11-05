import 'package:alimony_core/alimony_core.dart';
import 'package:equatable/equatable.dart';

/// Ответ пристава по документу шага спецблока (AG-0039, П8): последняя
/// подача этого плана с ответом. S8 сравнивает ответы показанного плана
/// и перечитанного — ответ появился или изменился, значит ход блока.
class PlanBlockAnswer extends Equatable {
  const PlanBlockAnswer({
    required this.blockId,
    required this.templateId,
    required this.stepNumber,
    required this.response,
    this.responseAt,
    this.refusalKind,
  });

  /// Блок шага — только блок из банка (D74).
  final String blockId;
  final String templateId;

  /// Номер шага — порядок, когда ответы появились в нескольких блоках.
  final int stepNumber;

  /// Не `none`: подача без ответа сюда не попадает.
  final SubmissionResponse response;
  final DateTime? responseAt;

  /// Вид отказа (D59): варианты А/Б/В «5.35.1» модель различает и по нему.
  final RefusalKind? refusalKind;

  /// Отпечаток ответа — в ключе идемпотентности хода после ответа: тот же
  /// ответ — тот же ход («Повторить»), исправленный — новый.
  String get fingerprint =>
      '$templateId:${response.name}:'
      '${responseAt?.toUtc().toIso8601String() ?? ''}:'
      '${refusalKind?.name ?? ''}';

  /// Первый в порядке шагов ответ [after], которого нет в [before]: ответ
  /// появился или у него сменился вид, дата или вид отказа. Стёртый ответ и
  /// удалённая подача хода не дают — в [after] их просто нет.
  static PlanBlockAnswer? firstChanged(
    List<PlanBlockAnswer> before,
    List<PlanBlockAnswer> after,
  ) => after
      .where((answer) => !before.any((old) => old._sameAnswer(answer)))
      .firstOrNull;

  bool _sameAnswer(PlanBlockAnswer other) =>
      blockId == other.blockId &&
      templateId == other.templateId &&
      response == other.response &&
      responseAt == other.responseAt &&
      refusalKind == other.refusalKind;

  @override
  List<Object?> get props => [
    blockId,
    templateId,
    stepNumber,
    response,
    responseAt,
    refusalKind,
  ];
}
