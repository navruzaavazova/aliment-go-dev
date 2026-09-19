import 'package:auth/auth.dart';

/// Адреса входа. Единственное место, где они заданы: модуль auth получает
/// их через DI, сам адресов не знает.
// TODO(AG-0006): политика конфиденциальности — где публикуется, ⏳ Q26;
// до ответа — заглушка на зарезервированном домене (RFC 2606), как у серверов.
const AuthConfig appAuthConfig = AuthConfig(
  privacyPolicyUrl: 'https://alimentgo.example/privacy',
);
