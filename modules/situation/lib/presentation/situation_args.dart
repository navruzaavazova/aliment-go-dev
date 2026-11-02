import 'package:equatable/equatable.dart';
import 'package:situation/domain/entities/situation_hint.dart';

/// С чем открывается S5.
///
/// - [SituationArgs.pending] — после анкеты: дела может ещё не быть (гость,
///   не ушла отправка). S5 найдёт дело из анкеты или создаст его на первом
///   «Разобрать» (D51); до того шапка — «Дело · Новое дело».
/// - [SituationArgs.existing] — по готовому делу: с S8 «Ситуация
///   изменилась», «Это не так» у допущения и «Изменить ответ» на S8-stop
///   (D58). Поле — черновик дела, иначе пустое: прошлого текста нет (D72).
///
/// [caseTitle] — подзаголовок «Дело · …». [disputedAssumption] — допущение
/// плана, которое человек опровергает: к полю дописывается строка
/// «Неверно: …». [hints] — набор чипс ситуации (D73): ставит вызывающий
/// экран по статусу дела, S5 статуса не знает.
class SituationArgs extends Equatable {
  const SituationArgs.pending({this.hints = SituationHintSet.all})
    : caseId = null,
      caseTitle = null,
      disputedAssumption = null;

  const SituationArgs.existing({
    required String this.caseId,
    required String this.caseTitle,
    this.disputedAssumption,
    this.hints = SituationHintSet.all,
  });

  final String? caseId;
  final String? caseTitle;
  final String? disputedAssumption;
  final SituationHintSet hints;

  /// Дело из анкеты, которое ещё может быть не создано.
  bool get isPending => caseId == null;

  @override
  List<Object?> get props => <Object?>[
    caseId,
    caseTitle,
    disputedAssumption,
    hints,
  ];
}
