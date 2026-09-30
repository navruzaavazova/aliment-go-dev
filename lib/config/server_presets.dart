import 'package:debug_service/debug_service.dart';

/// Адреса окружений. Единственное место, где они заданы: дебаг-модуль
/// получает их через DI, сам адресов не знает.
///
/// `dev` — Mockoon на Render (D57), пока нет бэкенда.
// TODO(AG-0004): `prod` — заглушка на зарезервированном домене (RFC 2606) —
// бэкенда пока нет, заменить реальными адресами, когда он появится.
const ServerPresets appServerPresets = ServerPresets(
  dev: 'https://alimentgo-mock.onrender.com',
  prod: 'https://api.alimentgo.example',
);
