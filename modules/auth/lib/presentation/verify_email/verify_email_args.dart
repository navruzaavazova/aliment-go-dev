import 'package:auth/domain/entities/email.dart';
import 'package:equatable/equatable.dart';

/// С чем открывается S1.3: куда ушёл код и когда можно просить новый.
///
/// Окно повтора — из ответа сервера: регистрации (`EmailSent`) или входа
/// в неподтверждённый аккаунт (`email_not_verified`). Откуда пришли,
/// экрану не важно: «назад» возвращает на предыдущий экран, верный код
/// ведёт на S1.4 (⏳ дизайнер №7).
class VerifyEmailArgs extends Equatable {
  const VerifyEmailArgs({required this.email, required this.resendAfter});

  final Email email;
  final Duration resendAfter;

  @override
  List<Object?> get props => <Object?>[email, resendAfter];
}
