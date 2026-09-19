import 'package:auth/domain/entities/auth_config.dart';
import 'package:auth/domain/entities/email.dart';
import 'package:auth/domain/entities/email_sent.dart';
import 'package:auth/domain/entities/password.dart';
import 'package:tokens/tokens.dart';

/// Общие данные тестов модуля. Почта — демо-адрес из макетов пакета дизайна.
final Email testEmail = Email.tryParse('m.ivanova@mail.ru')!;

const Password testPassword = Password('Пароль2026');

const EmailSent testEmailSent = EmailSent(resendAfter: Duration(seconds: 60));

const AuthToken testToken = AuthToken(
  accessToken: 'access',
  refreshToken: 'refresh',
);

const AuthConfig testConfig = AuthConfig(
  privacyPolicyUrl: 'https://alimentgo.example/privacy',
);
