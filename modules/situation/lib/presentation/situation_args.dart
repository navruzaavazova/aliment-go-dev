import 'package:equatable/equatable.dart';

/// С чем открывается S5.
///
/// - [caseId] — дело, по которому пойдёт ход; без него S5 не открывается
///   (после анкеты — D50).
/// - [caseTitle] — подзаголовок «Дело · …»: у `ScreenHeader back` он
///   обязателен (SPEC кита §4).
/// - [previousText] — `facts.situation.text` прошлого хода: вход «Ситуация
///   изменилась» с S3/S8 (придёт с модулем «Дело»). Есть — под пустым полем
///   кнопка «Прошлая ситуация».
class SituationArgs extends Equatable {
  const SituationArgs({
    required this.caseId,
    required this.caseTitle,
    this.previousText,
  });

  final String caseId;
  final String caseTitle;
  final String? previousText;

  @override
  List<Object?> get props => <Object?>[caseId, caseTitle, previousText];
}
