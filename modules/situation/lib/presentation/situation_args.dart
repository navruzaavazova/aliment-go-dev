import 'package:equatable/equatable.dart';

/// С чем открывается S5.
///
/// - [SituationArgs.pending] — после анкеты: дела может ещё не быть (гость,
///   не ушла отправка). S5 найдёт дело из анкеты или создаст его на первом
///   «Разобрать» (D51); до того шапка — «Дело · Новое дело».
/// - [SituationArgs.existing] — по готовому делу: с S8 «Ситуация
///   изменилась», «Это не так» у допущения и «Изменить ответ» на S8-stop
///   (D58). Поле предзаполнено: черновик дела, иначе [previousText].
///
/// [caseTitle] — подзаголовок «Дело · …». [previousText] —
/// `facts.situation.text` прошлого хода. [disputedAssumption] — допущение
/// плана, которое человек опровергает: к тексту дописывается строка
/// «Неверно: …».
class SituationArgs extends Equatable {
  const SituationArgs.pending()
    : caseId = null,
      caseTitle = null,
      previousText = null,
      disputedAssumption = null;

  const SituationArgs.existing({
    required String this.caseId,
    required String this.caseTitle,
    this.previousText,
    this.disputedAssumption,
  });

  final String? caseId;
  final String? caseTitle;
  final String? previousText;
  final String? disputedAssumption;

  /// Дело из анкеты, которое ещё может быть не создано.
  bool get isPending => caseId == null;

  @override
  List<Object?> get props => <Object?>[
    caseId,
    caseTitle,
    previousText,
    disputedAssumption,
  ];
}
