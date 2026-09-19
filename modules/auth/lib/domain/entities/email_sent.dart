import 'package:equatable/equatable.dart';

/// Письмо отправлено (код или ссылка) — ответ `EmailSent` контракта.
///
/// Единственный источник числа для отсчёта «Отправить снова можно через»:
/// клиент окно повтора не зашивает.
class EmailSent extends Equatable {
  const EmailSent({required this.resendAfter});

  /// Через сколько можно запросить письмо снова.
  final Duration resendAfter;

  @override
  List<Object?> get props => <Object?>[resendAfter];
}
