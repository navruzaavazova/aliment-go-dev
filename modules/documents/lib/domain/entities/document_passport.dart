import 'package:equatable/equatable.dart';

/// Паспорт документа на S9 (D61): название и строки «Зачем», «Адресат»,
/// «Как подать», «Срок ответа» / «Когда подавать». Тексты — каталога
/// клиента 🔒, адресат — из фактов дела. `null` — строки нет.
class DocumentPassport extends Equatable {
  const DocumentPassport({
    required this.title,
    this.purpose,
    this.addressee,
    this.howToSubmit,
    this.responseTerm,
    this.whenToSubmit,
  });

  final String title;
  final String? purpose;
  final DocumentAddressee? addressee;
  final String? howToSubmit;

  /// Готовый текст бейджа: «16 рабочих дней».
  final String? responseTerm;

  /// Вместо срока ответа, пока шаблона нет.
  final String? whenToSubmit;

  @override
  List<Object?> get props => [
    title,
    purpose,
    addressee,
    howToSubmit,
    responseTerm,
    whenToSubmit,
  ];
}

/// Адресат из `facts.enforcement`: пристав и ОСП. Подпись «Пристав …»
/// собирает экран — слово из словаря, имена — данные дела (ПДн).
class DocumentAddressee extends Equatable {
  const DocumentAddressee({this.bailiffName, this.ospName});

  final String? bailiffName;
  final String? ospName;

  @override
  List<Object?> get props => [bailiffName, ospName];
}
